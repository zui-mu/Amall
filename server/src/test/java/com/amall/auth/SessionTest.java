package com.amall.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.http.Cookie;
import java.nio.charset.StandardCharsets;
import java.util.Map;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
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
class SessionTest {

    private static final String TEST_ACCOUNT = "session_test_user";
    private static final String TEST_PASSWORD = "TestPass#12345";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @Autowired
    private PasswordEncoder passwordEncoder;

    private final ObjectMapper objectMapper = new ObjectMapper();

    @BeforeEach
    void createTestUser() {
        jdbcTemplate.update(
                "DELETE FROM user_sessions WHERE user_id IN (SELECT id FROM users WHERE account = ?)",
                TEST_ACCOUNT);
        jdbcTemplate.update("DELETE FROM users WHERE account = ?", TEST_ACCOUNT);
        jdbcTemplate.update(
                "INSERT INTO users (account, password_hash, nickname, avatar_url, status) VALUES (?, ?, ?, ?, 'ACTIVE')",
                TEST_ACCOUNT,
                passwordEncoder.encode(TEST_PASSWORD),
                "测试用户",
                "");
    }

    @Test
    void publicCatalogEndpointsRemainAvailableWithoutLogin() throws Exception {
        mockMvc.perform(get("/api/v1/products").param("page", "1").param("size", "10"))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/v1/categories")).andExpect(status().isOk());
        mockMvc.perform(get("/api/v1/home/sections")).andExpect(status().isOk());
        mockMvc.perform(get("/api/v1/home/banners")).andExpect(status().isOk());
    }

    @Test
    void bearerLoginMeAndLogoutFlowStoresOnlyTokenHash() throws Exception {
        JsonNode login = login(TEST_ACCOUNT, TEST_PASSWORD, null, 200);
        String token = login.path("data").path("token").asText();
        assertThat(token).isNotBlank();
        assertThat(login.path("data").path("user").path("account").asText()).isEqualTo(TEST_ACCOUNT);
        assertThat(login.path("data").path("user").path("nickname").asText()).isEqualTo("测试用户");
        assertThat(login.path("data").path("expiresAt").asText()).isNotBlank();

        String storedHash = jdbcTemplate.queryForObject(
                "SELECT token_hash FROM user_sessions WHERE user_id = "
                        + "(SELECT id FROM users WHERE account = ?) ORDER BY id DESC LIMIT 1",
                String.class,
                TEST_ACCOUNT);
        assertThat(storedHash).isEqualTo(SessionService.hashToken(token)).isNotEqualTo(token).hasSize(64);

        JsonNode me = performJson(get("/api/v1/auth/me").header("Authorization", "Bearer " + token), 200);
        assertThat(me.path("code").asText()).isEqualTo("OK");
        assertThat(me.path("data").path("account").asText()).isEqualTo(TEST_ACCOUNT);

        performJson(post("/api/v1/auth/logout").header("Authorization", "Bearer " + token), 200);
        JsonNode afterLogout = performJson(
                get("/api/v1/auth/me").header("Authorization", "Bearer " + token), 401);
        assertThat(afterLogout.path("code").asText()).isEqualTo("UNAUTHORIZED");
    }

    @Test
    void wrongPasswordUnknownAccountAndInvalidBodyDoNotLeakDetails() throws Exception {
        JsonNode wrongPassword = login(TEST_ACCOUNT, "WrongPassword#1", null, 401);
        assertThat(wrongPassword.path("code").asText()).isEqualTo("UNAUTHORIZED");
        assertThat(wrongPassword.path("message").asText()).isEqualTo("账号或密码错误");
        assertThat(wrongPassword.path("data").isNull()).isTrue();

        JsonNode unknown = login("no_such_account", TEST_PASSWORD, null, 401);
        assertThat(unknown.path("message").asText()).isEqualTo("账号或密码错误");
        assertThat(unknown.path("message").asText()).doesNotContain("no_such_account");

        mockMvc.perform(post("/api/v1/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"account\":\"\",\"password\":\"\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(result -> {
                    JsonNode body = objectMapper.readTree(
                            result.getResponse().getContentAsString(StandardCharsets.UTF_8));
                    assertThat(body.path("code").asText()).isEqualTo("VALIDATION_ERROR");
                    assertThat(body.path("data").isNull()).isTrue();
                });
    }

    @Test
    void expiredAndOneDeviceRevokedSessionsReturn401WithoutAffectingOtherSession() throws Exception {
        String tokenA = login(TEST_ACCOUNT, TEST_PASSWORD, null, 200).path("data").path("token").asText();
        String tokenB = login(TEST_ACCOUNT, TEST_PASSWORD, null, 200).path("data").path("token").asText();
        assertThat(tokenA).isNotEqualTo(tokenB);

        jdbcTemplate.update(
                "UPDATE user_sessions SET expires_at = DATE_SUB(NOW(3), INTERVAL 1 MINUTE) "
                        + "WHERE token_hash = ?",
                SessionService.hashToken(tokenA));
        performJson(get("/api/v1/auth/me").header("Authorization", "Bearer " + tokenA), 401);
        performJson(get("/api/v1/auth/me").header("Authorization", "Bearer " + tokenB), 200);

        performJson(post("/api/v1/auth/logout").header("Authorization", "Bearer " + tokenB), 200);
        performJson(get("/api/v1/auth/me").header("Authorization", "Bearer " + tokenB), 401);
    }

    @Test
    void webCookieLoginRequiresCsrfForLogoutAndUsesOnlyOneCredentialChannel() throws Exception {
        MvcResult loginResult = mockMvc.perform(post("/api/v1/auth/login")
                        .header(SessionAuthFilter.CLIENT_PLATFORM_HEADER, "web")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(loginBody(TEST_ACCOUNT, TEST_PASSWORD)))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode loginJson = objectMapper.readTree(
                loginResult.getResponse().getContentAsString(StandardCharsets.UTF_8));
        assertThat(loginJson.path("data").has("token")).isFalse();
        String setCookie = loginResult.getResponse().getHeader("Set-Cookie");
        assertThat(setCookie).contains("AMALL_SESSION=").contains("HttpOnly").contains("SameSite=Lax");
        Cookie sessionCookie = cookieFrom(loginResult, SessionAuthFilter.SESSION_COOKIE);

        JsonNode me = performJson(get("/api/v1/auth/me").cookie(sessionCookie), 200);
        assertThat(me.path("data").path("account").asText()).isEqualTo(TEST_ACCOUNT);

        MvcResult missingCsrf = mockMvc.perform(post("/api/v1/auth/logout").cookie(sessionCookie))
                .andExpect(status().isForbidden())
                .andReturn();
        assertThat(objectMapper.readTree(missingCsrf.getResponse().getContentAsString(StandardCharsets.UTF_8))
                        .path("code").asText())
                .isEqualTo("FORBIDDEN");

        MvcResult csrfResult = mockMvc.perform(get("/api/v1/auth/csrf").cookie(sessionCookie))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode csrfJson = objectMapper.readTree(
                csrfResult.getResponse().getContentAsString(StandardCharsets.UTF_8));
        String csrfToken = csrfJson.path("data").path("csrfToken").asText();
        assertThat(csrfToken).isNotBlank();
        assertThat(csrfJson.path("data").path("headerName").asText())
                .isEqualTo(SessionAuthFilter.CSRF_HEADER);
        Cookie csrfCookie = cookieFrom(csrfResult, SessionAuthFilter.CSRF_COOKIE);

        mockMvc.perform(post("/api/v1/auth/logout")
                        .cookie(sessionCookie, csrfCookie)
                        .header(SessionAuthFilter.CSRF_HEADER, csrfToken))
                .andExpect(status().isOk());
        performJson(get("/api/v1/auth/me").cookie(sessionCookie), 401);

        MvcResult secondLogin = mockMvc.perform(post("/api/v1/auth/login")
                        .header(SessionAuthFilter.CLIENT_PLATFORM_HEADER, "web")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(loginBody(TEST_ACCOUNT, TEST_PASSWORD)))
                .andExpect(status().isOk())
                .andReturn();
        Cookie validCookie = cookieFrom(secondLogin, SessionAuthFilter.SESSION_COOKIE);
        JsonNode bearerWins = performJson(
                get("/api/v1/auth/me")
                        .header("Authorization", "Bearer invalid-token")
                        .cookie(validCookie),
                401);
        assertThat(bearerWins.path("code").asText()).isEqualTo("UNAUTHORIZED");
    }

    @Test
    void migrationSeedsTwoIndependentDemoAccounts() throws Exception {
        Map<String, Object> row = jdbcTemplate.queryForMap(
                "SELECT COUNT(*) AS total, COUNT(DISTINCT password_hash) AS hashes "
                        + "FROM users WHERE account IN ('demo_a', 'demo_b') AND status = 'ACTIVE'");
        assertThat(((Number) row.get("total")).intValue()).isEqualTo(2);
        assertThat(((Number) row.get("hashes")).intValue()).isEqualTo(2);
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT COUNT(*) FROM users WHERE account = 'demo_a' AND password_hash LIKE '$2%'",
                        Integer.class))
                .isEqualTo(1);
    }

    private JsonNode login(String account, String password, String platform, int expectedStatus)
            throws Exception {
        MockHttpServletRequestBuilder request = post("/api/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content(loginBody(account, password));
        if (platform != null) {
            request.header(SessionAuthFilter.CLIENT_PLATFORM_HEADER, platform);
        }
        return performJson(request, expectedStatus);
    }

    private String loginBody(String account, String password) throws Exception {
        return objectMapper.writeValueAsString(Map.of("account", account, "password", password));
    }

    private JsonNode performJson(MockHttpServletRequestBuilder request, int expectedStatus) throws Exception {
        MvcResult result = mockMvc.perform(request)
                .andExpect(status().is(expectedStatus))
                .andReturn();
        return objectMapper.readTree(result.getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private static Cookie cookieFrom(MvcResult result, String name) {
        String header = result.getResponse().getHeader("Set-Cookie");
        assertThat(header).as("Set-Cookie header").isNotBlank();
        String[] parts = header.split(";");
        for (String part : parts) {
            String trimmed = part.trim();
            if (trimmed.startsWith(name + "=")) {
                return new Cookie(name, trimmed.substring(name.length() + 1));
            }
        }
        throw new AssertionError("Cookie not found: " + name);
    }
}
