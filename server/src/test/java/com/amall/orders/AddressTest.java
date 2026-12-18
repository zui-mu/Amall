package com.amall.orders;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.Map;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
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
class AddressTest {

    private static final String USER_A = "address_test_user_a";
    private static final String USER_B = "address_test_user_b";
    private static final String PASSWORD = "AddressPass#12345";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @Autowired
    private PasswordEncoder passwordEncoder;

    private final ObjectMapper objectMapper = new ObjectMapper();
    private String tokenA;
    private String tokenB;

    @BeforeEach
    void setup() throws Exception {
        deleteUser(USER_A);
        deleteUser(USER_B);
        createUser(USER_A, "地址用户A");
        createUser(USER_B, "地址用户B");
        tokenA = login(USER_A);
        tokenB = login(USER_B);
    }

    @Test
    void addressEndpointsRequireAuthentication() throws Exception {
        mockMvc.perform(get("/api/v1/addresses")).andExpect(status().isUnauthorized());
        mockMvc.perform(post("/api/v1/addresses")
                        .contentType("application/json")
                        .content(objectMapper.writeValueAsString(address("收货人", "13800000001", false))))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(patch("/api/v1/addresses/1")
                        .contentType("application/json")
                        .content("{\"isDefault\":true}"))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(delete("/api/v1/addresses/1")).andExpect(status().isUnauthorized());
    }

    @Test
    void createEditSetDefaultAndDeleteFlowWorks() throws Exception {
        JsonNode first = postAddress(tokenA, address("张三", "13800000001", false), 200).get("data");
        long firstId = first.get("id").asLong();
        assertThat(first.get("isDefault").asBoolean()).isTrue();
        assertThat(first.get("recipient").asText()).isEqualTo("张三");
        assertThat(first.get("phone").asText()).isEqualTo("13800000001");
        assertThat(first.get("province").asText()).isEqualTo("演示省");
        assertThat(first.get("city").asText()).isEqualTo("演示市");
        assertThat(first.get("district").asText()).isEqualTo("演示区");
        assertThat(first.get("detailAddress").asText()).isEqualTo("演示大道 1 号");

        JsonNode second = postAddress(tokenA, address("李四", "13800000002", false), 200).get("data");
        long secondId = second.get("id").asLong();
        assertThat(second.get("isDefault").asBoolean()).isFalse();

        JsonNode list = list(tokenA);
        assertThat(list).hasSize(2);
        assertThat(list.get(0).get("id").asLong()).isEqualTo(firstId);
        assertThat(list.get(0).get("isDefault").asBoolean()).isTrue();
        assertThat(list.get(1).get("isDefault").asBoolean()).isFalse();

        JsonNode defaulted = patchAddress(tokenA, secondId, Map.of("isDefault", true), 200).get("data");
        assertThat(defaulted.get("isDefault").asBoolean()).isTrue();
        JsonNode afterDefault = list(tokenA);
        assertThat(afterDefault.get(0).get("id").asLong()).isEqualTo(secondId);
        long defaultCount = afterDefault.findValuesAsText("isDefault").stream().filter("true"::equals).count();
        assertThat(defaultCount).isEqualTo(1);
        assertThat(afterDefault.get(1).get("isDefault").asBoolean()).isFalse();

        JsonNode edited = patchAddress(tokenA, secondId, Map.of("recipient", "李四改", "detailAddress", "演示路 9 号"), 200)
                .get("data");
        assertThat(edited.get("recipient").asText()).isEqualTo("李四改");
        assertThat(edited.get("detailAddress").asText()).isEqualTo("演示路 9 号");
        assertThat(edited.get("phone").asText()).isEqualTo("13800000002");
        assertThat(edited.get("isDefault").asBoolean()).isTrue();

        JsonNode backToFirst = patchAddress(tokenA, firstId, Map.of("isDefault", true), 200).get("data");
        assertThat(backToFirst.get("isDefault").asBoolean()).isTrue();
        JsonNode afterSwitch = list(tokenA);
        assertThat(afterSwitch.get(0).get("id").asLong()).isEqualTo(firstId);
        assertThat(afterSwitch.get(1).get("isDefault").asBoolean()).isFalse();

        JsonNode deleteResult = getJson(delete("/api/v1/addresses/" + firstId)
                .header("Authorization", "Bearer " + tokenA), 200);
        assertThat(deleteResult.get("code").asText()).isEqualTo("OK");
        JsonNode remaining = list(tokenA);
        assertThat(remaining).hasSize(1);
        assertThat(remaining.get(0).get("id").asLong()).isEqualTo(secondId);
        assertThat(remaining.get(0).get("isDefault").asBoolean()).isTrue();

        getJson(delete("/api/v1/addresses/" + secondId).header("Authorization", "Bearer " + tokenA), 200);
        assertThat(list(tokenA)).isEmpty();
        getJson(delete("/api/v1/addresses/" + secondId).header("Authorization", "Bearer " + tokenA), 404);
    }

    @Test
    void validationRejectsMissingAndInvalidFields() throws Exception {
        Map<String, Object> noRecipient = address("", "13800000001", false);
        assertValidation(postAddress(tokenA, noRecipient, 400));
        Map<String, Object> badPhone = address("张三", "12345", false);
        assertValidation(postAddress(tokenA, badPhone, 400));
        Map<String, Object> badPhonePrefix = address("张三", "12800000001", false);
        assertValidation(postAddress(tokenA, badPhonePrefix, 400));
        Map<String, Object> blankProvince = address("张三", "13800000001", false);
        blankProvince.put("province", " ");
        assertValidation(postAddress(tokenA, blankProvince, 400));
        Map<String, Object> blankCity = address("张三", "13800000001", false);
        blankCity.put("city", "");
        assertValidation(postAddress(tokenA, blankCity, 400));
        Map<String, Object> blankDistrict = address("张三", "13800000001", false);
        blankDistrict.put("district", "");
        assertValidation(postAddress(tokenA, blankDistrict, 400));
        Map<String, Object> blankDetail = address("张三", "13800000001", false);
        blankDetail.put("detailAddress", "");
        assertValidation(postAddress(tokenA, blankDetail, 400));
        assertValidation(getJson(post("/api/v1/addresses")
                .header("Authorization", "Bearer " + tokenA)
                .contentType("application/json")
                .content("{}"), 400));
        mockMvc.perform(patch("/api/v1/addresses/abc")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType("application/json")
                        .content("{\"isDefault\":true}"))
                .andExpect(status().isBadRequest());
        assertThat(list(tokenA)).isEmpty();
    }

    @Test
    void accountsCannotReadOrMutateEachOthersAddresses() throws Exception {
        JsonNode addressA = postAddress(tokenA, address("张三", "13800000001", true), 200).get("data");
        long idA = addressA.get("id").asLong();

        assertThat(list(tokenB)).isEmpty();
        JsonNode updateByB = patchAddress(tokenB, idA, Map.of("recipient", "越权"), 404);
        assertThat(updateByB.get("code").asText()).isEqualTo("NOT_FOUND");
        JsonNode deleteByB = getJson(delete("/api/v1/addresses/" + idA)
                .header("Authorization", "Bearer " + tokenB), 404);
        assertThat(deleteByB.get("code").asText()).isEqualTo("NOT_FOUND");

        JsonNode listA = list(tokenA);
        assertThat(listA).hasSize(1);
        assertThat(listA.get(0).get("recipient").asText()).isEqualTo("张三");
    }

    private Map<String, Object> address(String recipient, String phone, boolean isDefault) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("recipient", recipient);
        body.put("phone", phone);
        body.put("province", "演示省");
        body.put("city", "演示市");
        body.put("district", "演示区");
        body.put("detailAddress", "演示大道 1 号");
        body.put("isDefault", isDefault);
        return body;
    }

    private void deleteUser(String account) {
        jdbcTemplate.update(
                "DELETE FROM addresses WHERE user_id IN (SELECT id FROM users WHERE account = ?)",
                account);
        jdbcTemplate.update(
                "DELETE FROM cart_items WHERE user_id IN (SELECT id FROM users WHERE account = ?)",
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

    private String login(String account) throws Exception {
        JsonNode root = getJson(post("/api/v1/auth/login")
                .contentType("application/json")
                .content(objectMapper.writeValueAsString(Map.of("account", account, "password", PASSWORD))), 200);
        return root.get("data").get("token").asText();
    }

    private JsonNode postAddress(String token, Map<String, ?> body, int expectedStatus) throws Exception {
        return getJson(post("/api/v1/addresses")
                .header("Authorization", "Bearer " + token)
                .contentType("application/json")
                .content(objectMapper.writeValueAsString(body)), expectedStatus);
    }

    private JsonNode patchAddress(String token, long id, Map<String, ?> body, int expectedStatus)
            throws Exception {
        return getJson(patch("/api/v1/addresses/" + id)
                .header("Authorization", "Bearer " + token)
                .contentType("application/json")
                .content(objectMapper.writeValueAsString(body)), expectedStatus);
    }

    private JsonNode list(String token) throws Exception {
        return getJson(get("/api/v1/addresses").header("Authorization", "Bearer " + token), 200)
                .get("data");
    }

    private void assertValidation(JsonNode root) {
        assertThat(root.get("code").asText()).isEqualTo("VALIDATION_ERROR");
        assertThat(root.get("data").isNull()).isTrue();
        assertThat(root.get("message").asText()).isNotBlank();
    }

    private JsonNode getJson(MockHttpServletRequestBuilder request, int expectedStatus) throws Exception {
        MvcResult result = mockMvc.perform(request)
                .andExpect(status().is(expectedStatus))
                .andReturn();
        return objectMapper.readTree(result.getResponse().getContentAsString(StandardCharsets.UTF_8));
    }
}
