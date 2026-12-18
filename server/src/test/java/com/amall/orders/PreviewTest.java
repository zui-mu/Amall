package com.amall.orders;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import com.fasterxml.jackson.databind.JsonNode;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class PreviewTest extends OrderTestSupport {

    @BeforeEach
    void setUp() throws Exception {
        prepareBase();
    }

    @AfterEach
    void tearDown() {
        cleanupAll();
    }

    @Test
    void previewValidatesAuthenticationEmptyDuplicateForeignAddressAndCart() throws Exception {
        mockMvc.perform(post("/api/v1/orders/preview")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"addressId\":1,\"cartItemIds\":[1]}"))
                .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.status().isUnauthorized());

        long productId = createProductWithSku("预览商品基础", "标准", 350, 10);
        long sku = skuId(productId, "标准");
        long addressId = addAddress(tokenA, "预览收件人", "13800000011", "预览路 1 号");
        addCart(tokenA, sku, 3);
        long cartId = cartItemIdForSku(tokenA, sku);

        assertThat(preview(tokenA, addressId, List.of(), 400).get("code").asText())
                .isEqualTo("VALIDATION_ERROR");
        assertThat(preview(tokenA, addressId, List.of(cartId, cartId), 400).get("code").asText())
                .isEqualTo("VALIDATION_ERROR");
        assertThat(preview(tokenA, 999999, List.of(cartId), 404).get("code").asText())
                .isEqualTo("NOT_FOUND");
        assertThat(preview(tokenB, addressId, List.of(cartId), 404).get("code").asText())
                .isEqualTo("NOT_FOUND");
        long addressB = addAddress(tokenB, "用户B", "13800000012", "B 路 2 号");
        assertThat(preview(tokenB, addressB, List.of(cartId), 404).get("code").asText())
                .isEqualTo("NOT_FOUND");
    }

    @Test
    void previewReturnsLinesTotalsAndDoesNotMutateStockCartOrOrders() throws Exception {
        long productId = createProductWithSku("预览商品A5", "A5 单本", 350, 12);
        long sku = skuId(productId, "A5 单本");
        long addressId = addAddress(tokenA, "预览收件人", "13800000011", "预览路 1 号");
        addCart(tokenA, sku, 3);
        long cartId = cartItemIdForSku(tokenA, sku);
        int cartBefore = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM cart_items", Integer.class);
        int ordersBefore = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM orders", Integer.class);

        JsonNode root = preview(tokenA, addressId, List.of(cartId), 200);
        assertThat(root.get("code").asText()).isEqualTo("OK");
        JsonNode data = root.get("data");
        assertThat(data.get("address").get("recipient").asText()).isEqualTo("预览收件人");
        assertThat(data.get("items")).hasSize(1);
        JsonNode item = data.get("items").get(0);
        assertThat(item.get("cartItemId").asLong()).isEqualTo(cartId);
        assertThat(item.get("skuId").asLong()).isEqualTo(sku);
        assertThat(item.get("unitPriceCent").asInt()).isEqualTo(350);
        assertThat(item.get("quantity").asInt()).isEqualTo(3);
        assertThat(item.get("subtotalCent").asInt()).isEqualTo(1050);
        assertThat(data.get("goodsAmountCent").asInt()).isEqualTo(1050);
        assertThat(data.get("shippingFeeCent").asInt()).isZero();
        assertThat(data.get("payableAmountCent").asInt()).isEqualTo(1050);

        assertThat(skuStock(sku)).isEqualTo(12);
        assertThat(jdbcTemplate.queryForObject("SELECT COUNT(*) FROM cart_items", Integer.class))
                .isEqualTo(cartBefore);
        assertThat(jdbcTemplate.queryForObject("SELECT COUNT(*) FROM orders", Integer.class))
                .isEqualTo(ordersBefore);
    }

    @Test
    void previewRejectsOffShelfAndInsufficientStock() throws Exception {
        long productId = createProductWithSku("预览下架商品", "标准", 350, 5);
        long sku = skuId(productId, "标准");
        long addressId = addAddress(tokenA, "预览收件人", "13800000011", "预览路 1 号");
        addCart(tokenA, sku, 2);
        long cartId = cartItemIdForSku(tokenA, sku);

        jdbcTemplate.update("UPDATE product_skus SET stock = 1 WHERE id = ?", sku);
        assertThat(preview(tokenA, addressId, List.of(cartId), 409).get("code").asText())
                .isEqualTo("OUT_OF_STOCK");

        jdbcTemplate.update("UPDATE product_skus SET stock = 5 WHERE id = ?", sku);
        jdbcTemplate.update("UPDATE products SET status = 'OFF_SHELF' WHERE id = ?", productId);
        assertThat(preview(tokenA, addressId, List.of(cartId), 409).get("code").asText())
                .isEqualTo("SKU_UNAVAILABLE");

        jdbcTemplate.update("UPDATE products SET status = 'ON_SALE' WHERE id = ?", productId);
        jdbcTemplate.update("UPDATE product_skus SET status = 'OFF_SHELF' WHERE id = ?", sku);
        assertThat(preview(tokenA, addressId, List.of(cartId), 409).get("code").asText())
                .isEqualTo("SKU_UNAVAILABLE");
    }
}
