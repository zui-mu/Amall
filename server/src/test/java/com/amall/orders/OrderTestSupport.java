package com.amall.orders;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import javax.sql.DataSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

abstract class OrderTestSupport {

    protected static final String USER_A = "order_test_user_a";
    protected static final String USER_B = "order_test_user_b";
    protected static final String USER_C = "order_test_user_c";
    protected static final String PASSWORD = "OrderPass#12345";
    protected static final String COVER = "/images/products/101-1.png";

    @Autowired
    protected MockMvc mockMvc;

    @Autowired
    protected JdbcTemplate jdbcTemplate;

    @Autowired
    protected DataSource dataSource;

    @Autowired
    protected PasswordEncoder passwordEncoder;

    protected final ObjectMapper objectMapper = new ObjectMapper();
    protected final List<Long> createdProductIds = new ArrayList<>();
    protected String tokenA;
    protected String tokenB;
    protected String tokenC;

    protected void prepareBase() throws Exception {
        cleanupAll();
        seedFixture();
        createUser(USER_A, "订单用户A");
        createUser(USER_B, "订单用户B");
        createUser(USER_C, "订单用户C");
        tokenA = login(USER_A);
        tokenB = login(USER_B);
        tokenC = login(USER_C);
    }

    protected void cleanupAll() {
        for (String account : List.of(USER_A, USER_B, USER_C)) {
            cleanupUser(account);
        }
        for (Long productId : createdProductIds) {
            jdbcTemplate.update("DELETE FROM product_skus WHERE product_id = ?", productId);
            jdbcTemplate.update("DELETE FROM products WHERE id = ?", productId);
        }
        createdProductIds.clear();
    }

    protected void cleanupUser(String account) {
        jdbcTemplate.update(
                "DELETE FROM orders WHERE user_id IN (SELECT id FROM users WHERE account = ?)",
                account);
        jdbcTemplate.update(
                "DELETE FROM cart_items WHERE user_id IN (SELECT id FROM users WHERE account = ?)",
                account);
        jdbcTemplate.update(
                "DELETE FROM addresses WHERE user_id IN (SELECT id FROM users WHERE account = ?)",
                account);
        jdbcTemplate.update(
                "DELETE FROM user_sessions WHERE user_id IN (SELECT id FROM users WHERE account = ?)",
                account);
        jdbcTemplate.update("DELETE FROM users WHERE account = ?", account);
    }

    protected void seedFixture() throws Exception {
        Path fixturePath = Path.of("..", "fixtures", "catalog.sql").toAbsolutePath().normalize();
        assertThat(Files.isRegularFile(fixturePath)).isTrue();
        String sql = Files.readString(fixturePath, StandardCharsets.UTF_8)
                .replace("START TRANSACTION;", "")
                .replace("COMMIT;", "");
        ResourceDatabasePopulator populator = new ResourceDatabasePopulator(
                new ByteArrayResource(sql.getBytes(StandardCharsets.UTF_8)));
        populator.setSqlScriptEncoding("UTF-8");
        populator.execute(dataSource);
    }

    protected void createUser(String account, String nickname) {
        jdbcTemplate.update(
                "INSERT INTO users (account, password_hash, nickname, avatar_url, status) "
                        + "VALUES (?, ?, ?, '', 'ACTIVE')",
                account,
                passwordEncoder.encode(PASSWORD),
                nickname);
    }

    protected long userId(String account) {
        Long id = jdbcTemplate.queryForObject(
                "SELECT id FROM users WHERE account = ?", Long.class, account);
        assertThat(id).isNotNull();
        return id;
    }

    protected String login(String account) throws Exception {
        JsonNode root = getJson(post("/api/v1/auth/login")
                .contentType("application/json")
                .content(objectMapper.writeValueAsString(Map.of("account", account, "password", PASSWORD))), 200);
        return root.get("data").get("token").asText();
    }

    protected long createProductWithSku(String name, String specName, int priceCent, int stock) {
        jdbcTemplate.update(
                "INSERT INTO products (category_id, name, description, cover_url, images, status) "
                        + "VALUES (6, ?, '', ?, JSON_ARRAY(?), 'ON_SALE')",
                name, COVER, COVER);
        Long productId = jdbcTemplate.queryForObject(
                "SELECT id FROM products WHERE name = ?", Long.class, name);
        assertThat(productId).isNotNull();
        createdProductIds.add(productId);
        jdbcTemplate.update(
                "INSERT INTO product_skus (product_id, spec_name, price_cent, stock, status) "
                        + "VALUES (?, ?, ?, ?, 'ON_SALE')",
                productId, specName, priceCent, stock);
        return productId;
    }

    protected long skuId(long productId, String specName) {
        Long id = jdbcTemplate.queryForObject(
                "SELECT id FROM product_skus WHERE product_id = ? AND spec_name = ?",
                Long.class, productId, specName);
        assertThat(id).isNotNull();
        return id;
    }

    protected int skuStock(long skuId) {
        Integer stock = jdbcTemplate.queryForObject(
                "SELECT stock FROM product_skus WHERE id = ?", Integer.class, skuId);
        assertThat(stock).isNotNull();
        return stock;
    }

    protected long addAddress(String token, String recipient, String phone, String detailKey) throws Exception {
        Map<String, Object> body = new java.util.LinkedHashMap<>();
        body.put("recipient", recipient);
        body.put("phone", phone);
        body.put("province", "演示省");
        body.put("city", "演示市");
        body.put("district", "演示区");
        body.put("detailAddress", detailKey);
        body.put("isDefault", true);
        return getJson(post("/api/v1/addresses")
                .header("Authorization", "Bearer " + token)
                .contentType("application/json")
                .content(objectMapper.writeValueAsString(body)), 200)
                .get("data").get("id").asLong();
    }

    protected JsonNode addCart(String token, long skuId, int quantity) throws Exception {
        return getJson(post("/api/v1/cart/items")
                .header("Authorization", "Bearer " + token)
                .contentType("application/json")
                .content(objectMapper.writeValueAsString(Map.of("skuId", skuId, "quantity", quantity))), 200)
                .get("data");
    }

    protected Map<String, Object> submitItem(long cartItemId, long skuId, int quantity, int unitPriceCent) {
        Map<String, Object> item = new java.util.LinkedHashMap<>();
        item.put("cartItemId", cartItemId);
        item.put("skuId", skuId);
        item.put("quantity", quantity);
        item.put("unitPriceCent", unitPriceCent);
        return item;
    }

    protected JsonNode preview(String token, long addressId, List<Long> cartItemIds, int expectedStatus)
            throws Exception {
        return getJson(post("/api/v1/orders/preview")
                .header("Authorization", "Bearer " + token)
                .contentType("application/json")
                .content(objectMapper.writeValueAsString(
                        Map.of("addressId", addressId, "cartItemIds", cartItemIds))),
                expectedStatus);
    }

    protected JsonNode createOrder(
            String token, String key, long addressId, List<Map<String, Object>> items, int expectedStatus)
            throws Exception {
        MockHttpServletRequestBuilder request = post("/api/v1/orders")
                .header("Authorization", "Bearer " + token)
                .contentType("application/json")
                .content(objectMapper.writeValueAsString(Map.of("addressId", addressId, "items", items)));
        if (key != null) {
            request.header("Idempotency-Key", key);
        }
        return getJson(request, expectedStatus);
    }

    protected JsonNode getJson(MockHttpServletRequestBuilder request, int expectedStatus) throws Exception {
        MvcResult result = mockMvc.perform(request)
                .andExpect(status().is(expectedStatus))
                .andReturn();
        return objectMapper.readTree(result.getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    protected JsonNode getJson(String token, String path, int expectedStatus) throws Exception {
        return getJson(get(path).header("Authorization", "Bearer " + token), expectedStatus);
    }

    protected JsonNode postJson(String token, String path, int expectedStatus) throws Exception {
        return getJson(post(path).header("Authorization", "Bearer " + token), expectedStatus);
    }

    protected long cartItemIdForSku(String token, long skuId) throws Exception {
        JsonNode data = getJson(token, "/api/v1/cart/items", 200).get("data");
        for (JsonNode item : data.get("items")) {
            if (item.get("skuId").asLong() == skuId) {
                return item.get("id").asLong();
            }
        }
        throw new AssertionError("cart item not found for sku " + skuId);
    }
}
