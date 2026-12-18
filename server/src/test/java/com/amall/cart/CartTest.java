package com.amall.cart;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.amall.auth.SessionAuthFilter;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.http.Cookie;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.transaction.annotation.Transactional;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@Transactional
class CartTest {

    private static final String USER_A = "cart_test_user_a";
    private static final String USER_B = "cart_test_user_b";
    private static final String PASSWORD = "CartPass#12345";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @Autowired
    private DataSource dataSource;

    @Autowired
    private PasswordEncoder passwordEncoder;

    private final ObjectMapper objectMapper = new ObjectMapper();
    private String tokenA;
    private String tokenB;

    @BeforeEach
    void setup() throws Exception {
        deleteUser(USER_A);
        deleteUser(USER_B);
        seedFixture();
        createUser(USER_A, "购物车用户A");
        createUser(USER_B, "购物车用户B");
        tokenA = login(USER_A);
        tokenB = login(USER_B);
    }

    @Test
    void cartEndpointsRequireLoginAndPreserveWebCsrfProtection() throws Exception {
        mockMvc.perform(get("/api/v1/cart/items")).andExpect(status().isUnauthorized());
        mockMvc.perform(post("/api/v1/cart/items")
                        .contentType("application/json")
                        .content("{\"skuId\":10101,\"quantity\":1}"))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/v1/cart/items").header("Authorization", "Bearer invalid"))
                .andExpect(status().isUnauthorized());

        MvcResult loginResult = mockMvc.perform(post("/api/v1/auth/login")
                        .header(SessionAuthFilter.CLIENT_PLATFORM_HEADER, "web")
                        .contentType("application/json")
                        .content(loginBody(USER_A)))
                .andExpect(status().isOk())
                .andReturn();
        Cookie sessionCookie = cookie(loginResult, SessionAuthFilter.SESSION_COOKIE);
        mockMvc.perform(post("/api/v1/cart/items")
                        .cookie(sessionCookie)
                        .contentType("application/json")
                        .content("{\"skuId\":10101,\"quantity\":1}"))
                .andExpect(status().isForbidden());

        MvcResult csrfResult = mockMvc.perform(get("/api/v1/auth/csrf").cookie(sessionCookie))
                .andExpect(status().isOk())
                .andReturn();
        String csrfToken = objectMapper.readTree(
                        csrfResult.getResponse().getContentAsString(StandardCharsets.UTF_8))
                .path("data").path("csrfToken").asText();
        Cookie csrfCookie = cookie(csrfResult, SessionAuthFilter.CSRF_COOKIE);
        mockMvc.perform(post("/api/v1/cart/items")
                        .cookie(sessionCookie, csrfCookie)
                        .header(SessionAuthFilter.CSRF_HEADER, csrfToken)
                        .contentType("application/json")
                        .content("{\"skuId\":10101,\"quantity\":1}"))
                .andExpect(status().isOk());
    }

    @Test
    void sameSkuMergesDifferentSkusStaySeparateAndStockIsNotDeducted() throws Exception {
        int stockBefore = jdbcTemplate.queryForObject(
                "SELECT stock FROM product_skus WHERE id = 10101", Integer.class);

        JsonNode first = add(tokenA, 10101, 2, 200).get("data");
        assertThat(first.get("items")).hasSize(1);
        assertThat(first.get("items").get(0).get("quantity").asInt()).isEqualTo(2);
        assertThat(first.get("items").get(0).get("subtotalCent").asInt()).isEqualTo(700);
        assertThat(first.get("totalQuantity").asInt()).isEqualTo(2);
        assertThat(first.get("totalAmountCent").asInt()).isEqualTo(700);
        long itemId = first.get("items").get(0).get("id").asLong();

        JsonNode merged = add(tokenA, 10101, 1, 200).get("data");
        assertThat(merged.get("items")).hasSize(1);
        assertThat(merged.get("items").get(0).get("id").asLong()).isEqualTo(itemId);
        assertThat(merged.get("items").get(0).get("quantity").asInt()).isEqualTo(3);
        assertThat(merged.get("items").get(0).get("subtotalCent").asInt()).isEqualTo(1050);

        JsonNode addedB = add(tokenA, 10102, 2, 200).get("data");
        assertThat(addedB.get("items")).hasSize(2);
        assertThat(addedB.get("items").get(0).get("skuId").asLong()).isEqualTo(10101L);
        assertThat(addedB.get("items").get(1).get("skuId").asLong()).isEqualTo(10102L);
        assertThat(addedB.get("totalQuantity").asInt()).isEqualTo(5);
        assertThat(addedB.get("totalAmountCent").asInt()).isEqualTo(1950);
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT COUNT(*) FROM cart_items WHERE user_id = "
                                + "(SELECT id FROM users WHERE account = ?)",
                        Integer.class,
                        USER_A))
                .isEqualTo(2);
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT stock FROM product_skus WHERE id = 10101", Integer.class))
                .isEqualTo(stockBefore);

        JsonNode fetched = getJson(get("/api/v1/cart/items").header("Authorization", "Bearer " + tokenA), 200)
                .get("data");
        assertEquals(fetched, addedB);
    }

    @Test
    void quantityBoundsStockOnSaleAndProductStatusAreEnforced() throws Exception {
        assertBad(post("/api/v1/cart/items")
                .header("Authorization", "Bearer " + tokenA)
                .contentType("application/json")
                .content("{}"), 400);
        assertBad(post("/api/v1/cart/items")
                .header("Authorization", "Bearer " + tokenA)
                .contentType("application/json")
                .content("{\"skuId\":10101}"), 400);
        assertBad(post("/api/v1/cart/items")
                .header("Authorization", "Bearer " + tokenA)
                .contentType("application/json")
                .content("{\"skuId\":10101,\"quantity\":0}"), 400);
        assertBad(post("/api/v1/cart/items")
                .header("Authorization", "Bearer " + tokenA)
                .contentType("application/json")
                .content("{\"skuId\":10101,\"quantity\":-1}"), 400);
        JsonNode overStock = add(tokenA, 10101, 201, 409);
        assertThat(overStock.get("code").asText()).isEqualTo("OUT_OF_STOCK");

        jdbcTemplate.update("UPDATE product_skus SET stock = 0 WHERE id = 10101");
        assertThat(add(tokenA, 10101, 1, 409).get("code").asText()).isEqualTo("OUT_OF_STOCK");
        jdbcTemplate.update("UPDATE product_skus SET stock = 200 WHERE id = 10101");

        jdbcTemplate.update("UPDATE products SET status = 'OFF_SHELF' WHERE id = 101");
        assertThat(add(tokenA, 10101, 1, 409).get("code").asText()).isEqualTo("SKU_UNAVAILABLE");
        jdbcTemplate.update("UPDATE products SET status = 'ON_SALE' WHERE id = 101");
        jdbcTemplate.update("UPDATE product_skus SET status = 'OFF_SHELF' WHERE id = 10102");
        assertThat(add(tokenA, 10102, 1, 409).get("code").asText()).isEqualTo("SKU_UNAVAILABLE");
        jdbcTemplate.update("UPDATE product_skus SET status = 'ON_SALE' WHERE id = 10102");

        long itemId = add(tokenA, 10101, 2, 200).get("data").get("items").get(0).get("id").asLong();
        assertThat(patchItem(tokenA, itemId, Map.of("quantity", 0), 400).get("code").asText())
                .isEqualTo("VALIDATION_ERROR");
        assertThat(patchItem(tokenA, itemId, Map.of("quantity", 201), 409).get("code").asText())
                .isEqualTo("OUT_OF_STOCK");
        JsonNode updated = patchItem(tokenA, itemId, Map.of("quantity", 5), 200).get("data");
        assertThat(updated.get("items").get(0).get("quantity").asInt()).isEqualTo(5);
        assertThat(updated.get("totalAmountCent").asInt()).isEqualTo(1750);
        assertBad(patchRequest(tokenA, itemId, Map.of()), 400);
    }

    @Test
    void accountsAreIsolatedAndDeleteOnlyRemovesOwnItem() throws Exception {
        JsonNode cartA = add(tokenA, 10101, 2, 200).get("data");
        long itemId = cartA.get("items").get(0).get("id").asLong();
        JsonNode cartB = add(tokenB, 10102, 1, 200).get("data");
        long itemB = cartB.get("items").get(0).get("id").asLong();
        assertThat(itemB).isNotEqualTo(itemId);

        JsonNode listB = getJson(get("/api/v1/cart/items").header("Authorization", "Bearer " + tokenB), 200)
                .get("data");
        assertThat(listB.get("items")).hasSize(1);
        assertThat(listB.get("items").get(0).get("skuId").asLong()).isEqualTo(10102L);

        assertThat(patchItem(tokenB, itemId, Map.of("quantity", 1), 404).get("code").asText())
                .isEqualTo("NOT_FOUND");
        assertThat(deleteJson(tokenB, itemId, 404).get("code").asText())
                .isEqualTo("NOT_FOUND");

        JsonNode stillA = getJson(get("/api/v1/cart/items").header("Authorization", "Bearer " + tokenA), 200)
                .get("data");
        assertThat(stillA.get("items")).hasSize(1);
        assertThat(stillA.get("items").get(0).get("quantity").asInt()).isEqualTo(2);

        JsonNode afterDelete = deleteJson(tokenA, itemId, 200).get("data");
        assertThat(afterDelete.get("items")).isEmpty();
        assertThat(afterDelete.get("totalQuantity").asInt()).isZero();
        assertThat(deleteJson(tokenA, itemId, 404).get("code").asText()).isEqualTo("NOT_FOUND");
    }

    private void deleteUser(String account) {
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

    private void createUser(String account, String nickname) {
        jdbcTemplate.update(
                "INSERT INTO users (account, password_hash, nickname, avatar_url, status) "
                        + "VALUES (?, ?, ?, '', 'ACTIVE')",
                account,
                passwordEncoder.encode(PASSWORD),
                nickname);
    }

    private void seedFixture() throws Exception {
        Path fixturePath = Path.of("..", "fixtures", "catalog.sql").toAbsolutePath().normalize();
        String sql = Files.readString(fixturePath, StandardCharsets.UTF_8)
                .replace("START TRANSACTION;", "")
                .replace("COMMIT;", "");
        ResourceDatabasePopulator populator = new ResourceDatabasePopulator(
                new ByteArrayResource(sql.getBytes(StandardCharsets.UTF_8)));
        populator.setSqlScriptEncoding("UTF-8");
        populator.execute(dataSource);
    }

    private String login(String account) throws Exception {
        JsonNode root = getJson(post("/api/v1/auth/login")
                        .contentType("application/json")
                        .content(loginBody(account)), 200);
        return root.get("data").get("token").asText();
    }

    private String loginBody(String account) throws Exception {
        return objectMapper.writeValueAsString(Map.of("account", account, "password", PASSWORD));
    }

    private JsonNode add(String token, long skuId, int quantity, int expectedStatus) throws Exception {
        return getJson(post("/api/v1/cart/items")
                .header("Authorization", "Bearer " + token)
                .contentType("application/json")
                .content(objectMapper.writeValueAsString(Map.of("skuId", skuId, "quantity", quantity))),
                expectedStatus);
    }

    private JsonNode patchItem(String token, long id, Map<String, Object> body, int expectedStatus)
            throws Exception {
        return getJson(patchRequest(token, id, body), expectedStatus);
    }

    private MockHttpServletRequestBuilder patchRequest(
            String token, long id, Map<String, Object> body) throws Exception {
        return patch("/api/v1/cart/items/" + id)
                .header("Authorization", "Bearer " + token)
                .contentType("application/json")
                .content(body == null ? "null" : objectMapper.writeValueAsString(body));
    }

    private void assertBad(MockHttpServletRequestBuilder request, int expectedStatus) throws Exception {
        JsonNode root = getJson(request, expectedStatus);
        assertThat(root.get("code").asText()).isEqualTo("VALIDATION_ERROR");
        assertThat(root.get("data").isNull()).isTrue();
    }

    private JsonNode deleteJson(String token, long id, int expectedStatus) throws Exception {
        return getJson(delete("/api/v1/cart/items/" + id)
                .header("Authorization", "Bearer " + token), expectedStatus);
    }

    private JsonNode getJson(MockHttpServletRequestBuilder request, int expectedStatus)
            throws Exception {
        MvcResult result = mockMvc.perform(request)
                .andExpect(status().is(expectedStatus))
                .andReturn();
        return objectMapper.readTree(result.getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private static Cookie cookie(MvcResult result, String name) {
        String header = result.getResponse().getHeader("Set-Cookie");
        for (String part : header.split(";")) {
            String trimmed = part.trim();
            if (trimmed.startsWith(name + "=")) {
                return new Cookie(name, trimmed.substring(name.length() + 1));
            }
        }
        throw new AssertionError("Cookie not found: " + name);
    }

    private void assertEquals(JsonNode actual, JsonNode expected) {
        assertThat(actual).isEqualTo(expected);
    }
}
