package com.amall.orders;

import static org.assertj.core.api.Assertions.assertThat;

import com.fasterxml.jackson.databind.JsonNode;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class OrderFlowTest extends OrderTestSupport {

    @BeforeEach
    void setUp() throws Exception {
        prepareBase();
    }

    @AfterEach
    void tearDown() {
        cleanupAll();
    }

    @Test
    void createOrderDeductsStockDeletesOnlySelectedCartAndReplaysIdempotentlyWithSnapshots()
            throws Exception {
        long p1 = createProductWithSku("下单商品一", "A5 单本", 350, 20);
        long p2 = createProductWithSku("下单商品二", "B5 单本", 450, 20);
        long p3 = createProductWithSku("保留商品三", "三本装", 990, 20);
        long sku1 = skuId(p1, "A5 单本");
        long sku2 = skuId(p2, "B5 单本");
        long sku3 = skuId(p3, "三本装");
        long addressId = addAddress(tokenA, "下单收件人", "13800000021", "下单路 1 号");
        addCart(tokenA, sku1, 3);
        addCart(tokenA, sku2, 1);
        addCart(tokenA, sku3, 2);
        long cart1 = cartItemIdForSku(tokenA, sku1);
        long cart2 = cartItemIdForSku(tokenA, sku2);
        long cart3 = cartItemIdForSku(tokenA, sku3);

        List<Map<String, Object>> items = List.of(
                submitItem(cart1, sku1, 3, 350),
                submitItem(cart2, sku2, 1, 450));
        JsonNode created = createOrder(tokenA, "key-normal-1", addressId, items, 200);
        assertThat(created.get("code").asText()).isEqualTo("OK");
        JsonNode order = created.get("data");
        long orderId = order.get("id").asLong();
        String orderNo = order.get("orderNo").asText();
        assertThat(orderNo).isNotBlank();
        assertThat(order.get("status").asText()).isEqualTo("PENDING_PAYMENT");
        assertThat(order.get("goodsAmountCent").asInt()).isEqualTo(1500);
        assertThat(order.get("shippingFeeCent").asInt()).isZero();
        assertThat(order.get("payableAmountCent").asInt()).isEqualTo(1500);
        assertThat(order.get("recipient").asText()).isEqualTo("下单收件人");
        assertThat(order.get("items")).hasSize(2);
        assertThat(order.get("items").get(0).get("productName").asText()).isEqualTo("下单商品一");
        assertThat(order.get("items").get(0).get("unitPriceCent").asInt()).isEqualTo(350);
        assertThat(order.get("items").get(1).get("productName").asText()).isEqualTo("下单商品二");
        assertThat(skuStock(sku1)).isEqualTo(17);
        assertThat(skuStock(sku2)).isEqualTo(19);
        assertThat(skuStock(sku3)).isEqualTo(20);
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT COUNT(*) FROM orders WHERE user_id = ?",
                        Integer.class, userId(USER_A)))
                .isEqualTo(1);
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT COUNT(*) FROM order_items WHERE order_id = ?", Integer.class, orderId))
                .isEqualTo(2);
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT COUNT(*) FROM cart_items WHERE user_id = ? AND id IN (?, ?)",
                        Integer.class, userId(USER_A), cart1, cart2))
                .isZero();
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT quantity FROM cart_items WHERE id = ?", Integer.class, cart3))
                .isEqualTo(2);

        JsonNode replay = createOrder(tokenA, "key-normal-1", addressId, items, 200).get("data");
        assertThat(replay.get("id").asLong()).isEqualTo(orderId);
        assertThat(replay.get("orderNo").asText()).isEqualTo(orderNo);
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT COUNT(*) FROM orders WHERE user_id = ?",
                        Integer.class, userId(USER_A)))
                .isEqualTo(1);
        assertThat(skuStock(sku1)).isEqualTo(17);
        assertThat(skuStock(sku2)).isEqualTo(19);
        assertThat(preview(tokenA, addressId, List.of(cart1), 404).get("code").asText())
                .isEqualTo("NOT_FOUND");

        List<Map<String, Object>> different = List.of(
                submitItem(cart1, sku1, 3, 351),
                submitItem(cart2, sku2, 1, 450));
        assertThat(createOrder(tokenA, "key-normal-1", addressId, different, 409).get("code").asText())
                .isEqualTo("IDEMPOTENCY_CONFLICT");
        assertThat(skuStock(sku1)).isEqualTo(17);

        jdbcTemplate.update("UPDATE products SET name = '改名商品', cover_url = '/x.png' WHERE id = ?", p1);
        jdbcTemplate.update("UPDATE product_skus SET price_cent = 999 WHERE id = ?", sku1);
        mockMvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch(
                        "/api/v1/addresses/" + addressId)
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType("application/json")
                        .content("{\"recipient\":\"改名收件人\",\"detailAddress\":\"改名地址\"}"))
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.status().isOk());
        JsonNode snapshot = getJson(tokenA, "/api/v1/orders/" + orderId, 200).get("data");
        assertThat(snapshot.get("recipient").asText()).isEqualTo("下单收件人");
        assertThat(snapshot.get("detailAddress").asText()).isEqualTo("下单路 1 号");
        assertThat(snapshot.get("items").get(0).get("productName").asText()).isEqualTo("下单商品一");
        assertThat(snapshot.get("items").get(0).get("unitPriceCent").asInt()).isEqualTo(350);
        assertThat(snapshot.get("items").get(0).get("coverUrl").asText()).isEqualTo(COVER);
    }

    @Test
    void createOrderRejectsMissingKeyPriceChangeCartChangeStockAndMultiSkuRollback()
            throws Exception {
        long p1 = createProductWithSku("校验商品一", "标准", 350, 5);
        long sku1 = skuId(p1, "标准");
        long addressId = addAddress(tokenA, "校验收件人", "13800000022", "校验路 1 号");
        addCart(tokenA, sku1, 2);
        long cart1 = cartItemIdForSku(tokenA, sku1);
        List<Map<String, Object>> items = List.of(submitItem(cart1, sku1, 2, 350));

        assertThat(createOrder(tokenA, null, addressId, items, 400).get("code").asText())
                .isEqualTo("VALIDATION_ERROR");
        assertThat(createOrder(tokenA, "key-empty", addressId, List.of(), 400).get("code").asText())
                .isEqualTo("VALIDATION_ERROR");

        jdbcTemplate.update("UPDATE product_skus SET price_cent = 400 WHERE id = ?", sku1);
        assertThat(createOrder(tokenA, "key-price", addressId, items, 409).get("code").asText())
                .isEqualTo("PRICE_CHANGED");
        assertThat(jdbcTemplate.queryForObject("SELECT COUNT(*) FROM orders", Integer.class)).isZero();
        assertThat(skuStock(sku1)).isEqualTo(5);
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT quantity FROM cart_items WHERE id = ?", Integer.class, cart1))
                .isEqualTo(2);

        jdbcTemplate.update("UPDATE product_skus SET price_cent = 350 WHERE id = ?", sku1);
        jdbcTemplate.update("UPDATE cart_items SET quantity = 3 WHERE id = ?", cart1);
        assertThat(createOrder(tokenA, "key-cart", addressId, items, 409).get("code").asText())
                .isEqualTo("CART_CHANGED");

        jdbcTemplate.update("UPDATE cart_items SET quantity = 2 WHERE id = ?", cart1);
        jdbcTemplate.update("UPDATE product_skus SET stock = 1 WHERE id = ?", sku1);
        assertThat(createOrder(tokenA, "key-stock", addressId, items, 409).get("code").asText())
                .isEqualTo("OUT_OF_STOCK");
        assertThat(jdbcTemplate.queryForObject("SELECT COUNT(*) FROM orders", Integer.class)).isZero();
        assertThat(skuStock(sku1)).isEqualTo(1);
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT quantity FROM cart_items WHERE id = ?", Integer.class, cart1))
                .isEqualTo(2);

        long p2 = createProductWithSku("校验商品二", "标准", 450, 5);
        long p3 = createProductWithSku("校验商品三", "标准", 990, 1);
        long sku2 = skuId(p2, "标准");
        long sku3 = skuId(p3, "标准");
        addCart(tokenA, sku2, 2);
        addCart(tokenA, sku3, 1);
        long cart2 = cartItemIdForSku(tokenA, sku2);
        long cart3 = cartItemIdForSku(tokenA, sku3);
        jdbcTemplate.update("UPDATE cart_items SET quantity = 2 WHERE id = ?", cart3);
        List<Map<String, Object>> multi = List.of(
                submitItem(cart1, sku1, 2, 350),
                submitItem(cart2, sku2, 2, 450),
                submitItem(cart3, sku3, 2, 990));
        jdbcTemplate.update("UPDATE product_skus SET stock = 5 WHERE id = ?", sku1);
        assertThat(createOrder(tokenA, "key-multi-rollback", addressId, multi, 409).get("code").asText())
                .isEqualTo("OUT_OF_STOCK");
        assertThat(jdbcTemplate.queryForObject("SELECT COUNT(*) FROM orders", Integer.class)).isZero();
        assertThat(jdbcTemplate.queryForObject("SELECT COUNT(*) FROM order_items", Integer.class)).isZero();
        assertThat(skuStock(sku1)).isEqualTo(5);
        assertThat(skuStock(sku2)).isEqualTo(5);
        assertThat(skuStock(sku3)).isEqualTo(1);
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT COUNT(*) FROM cart_items WHERE user_id = ?",
                        Integer.class, userId(USER_A)))
                .isEqualTo(3);
    }

    @Test
    void orderStateTransitionsListPagingFiltersSnapshotsAndOwnershipAreEnforced() throws Exception {
        long productId = createProductWithSku("状态商品", "标准", 350, 10);
        long sku = skuId(productId, "标准");
        long addressId = addAddress(tokenA, "状态收件人", "13800000023", "状态路 1 号");

        addCart(tokenA, sku, 2);
        long cart1 = cartItemIdForSku(tokenA, sku);
        JsonNode order1 = createOrder(tokenA, "state-key-1", addressId,
                List.of(submitItem(cart1, sku, 2, 350)), 200).get("data");
        long orderId1 = order1.get("id").asLong();
        assertThat(skuStock(sku)).isEqualTo(8);

        assertThat(postJson(tokenA, "/api/v1/orders/" + orderId1 + "/confirm", 409)
                .get("code").asText()).isEqualTo("INVALID_ORDER_STATE");
        JsonNode paid = postJson(tokenA, "/api/v1/orders/" + orderId1 + "/mock-pay", 200).get("data");
        assertThat(paid.get("status").asText()).isEqualTo("PENDING_RECEIPT");
        assertThat(paid.get("paidAt").isTextual()).isTrue();
        assertThat(postJson(tokenA, "/api/v1/orders/" + orderId1 + "/cancel", 409)
                .get("code").asText()).isEqualTo("INVALID_ORDER_STATE");
        JsonNode completed = postJson(tokenA, "/api/v1/orders/" + orderId1 + "/confirm", 200).get("data");
        assertThat(completed.get("status").asText()).isEqualTo("COMPLETED");
        assertThat(completed.get("completedAt").isTextual()).isTrue();
        assertThat(postJson(tokenA, "/api/v1/orders/" + orderId1 + "/mock-pay", 409)
                .get("code").asText()).isEqualTo("INVALID_ORDER_STATE");

        addCart(tokenA, sku, 2);
        long cart2 = cartItemIdForSku(tokenA, sku);
        JsonNode order2 = createOrder(tokenA, "state-key-2", addressId,
                List.of(submitItem(cart2, sku, 2, 350)), 200).get("data");
        long orderId2 = order2.get("id").asLong();
        assertThat(skuStock(sku)).isEqualTo(6);
        JsonNode cancelled = postJson(tokenA, "/api/v1/orders/" + orderId2 + "/cancel", 200).get("data");
        assertThat(cancelled.get("status").asText()).isEqualTo("CANCELLED");
        assertThat(cancelled.get("cancelledAt").isTextual()).isTrue();
        assertThat(skuStock(sku)).isEqualTo(8);
        assertThat(postJson(tokenA, "/api/v1/orders/" + orderId2 + "/cancel", 409)
                .get("code").asText()).isEqualTo("INVALID_ORDER_STATE");
        assertThat(postJson(tokenA, "/api/v1/orders/" + orderId2 + "/mock-pay", 409)
                .get("code").asText()).isEqualTo("INVALID_ORDER_STATE");
        assertThat(skuStock(sku)).isEqualTo(8);

        JsonNode page1 = getJson(tokenA, "/api/v1/orders?page=1&size=1", 200).get("data");
        assertThat(page1.get("total").asLong()).isEqualTo(2);
        assertThat(page1.get("hasMore").asBoolean()).isTrue();
        assertThat(page1.get("items")).hasSize(1);
        JsonNode page2 = getJson(tokenA, "/api/v1/orders?page=2&size=1", 200).get("data");
        assertThat(page2.get("hasMore").asBoolean()).isFalse();
        assertThat(page2.get("items")).hasSize(1);
        JsonNode filtered = getJson(tokenA, "/api/v1/orders?status=COMPLETED", 200).get("data");
        assertThat(filtered.get("total").asLong()).isEqualTo(1);
        assertThat(filtered.get("items").get(0).get("id").asLong()).isEqualTo(orderId1);
        getJson(tokenA, "/api/v1/orders?status=UNKNOWN", 400);
        getJson(tokenA, "/api/v1/orders?page=0", 400);
        getJson(tokenA, "/api/v1/orders?size=51", 400);

        jdbcTemplate.update("UPDATE products SET name = '已改名状态商品' WHERE id = ?", productId);
        mockMvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch(
                        "/api/v1/addresses/" + addressId)
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType("application/json")
                        .content("{\"recipient\":\"已改名收件人\"}"))
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.status().isOk());
        JsonNode snapshot = getJson(tokenA, "/api/v1/orders/" + orderId1, 200).get("data");
        assertThat(snapshot.get("recipient").asText()).isEqualTo("状态收件人");
        assertThat(snapshot.get("items").get(0).get("productName").asText()).isEqualTo("状态商品");

        JsonNode listB = getJson(tokenB, "/api/v1/orders", 200).get("data");
        assertThat(listB.get("total").asLong()).isZero();
        assertThat(listB.get("items")).isEmpty();
        getJson(tokenB, "/api/v1/orders/" + orderId1, 404);
        assertThat(postJson(tokenB, "/api/v1/orders/" + orderId1 + "/mock-pay", 404).get("code").asText())
                .isEqualTo("NOT_FOUND");
        assertThat(postJson(tokenB, "/api/v1/orders/" + orderId1 + "/cancel", 404).get("code").asText())
                .isEqualTo("NOT_FOUND");
        assertThat(postJson(tokenB, "/api/v1/orders/" + orderId1 + "/confirm", 404).get("code").asText())
                .isEqualTo("NOT_FOUND");
    }
}
