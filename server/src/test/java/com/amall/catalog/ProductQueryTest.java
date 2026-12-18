package com.amall.catalog;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.transaction.annotation.Transactional;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@Transactional
class ProductQueryTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @Autowired
    private DataSource dataSource;

    private final ObjectMapper objectMapper = new ObjectMapper();

    @BeforeEach
    void seedFixtureInsideTransaction() throws Exception {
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

    @Test
    void defaultPaginationReturnsFirstTenProductsInStableOrder() throws Exception {
        JsonNode root = getJson(get("/api/v1/products"), 200);
        assertThat(root.get("code").asText()).isEqualTo("OK");
        assertThat(root.get("message").asText()).isEqualTo("查询成功");

        JsonNode data = root.get("data");
        assertThat(data.get("page").isInt()).isTrue();
        assertThat(data.get("page").asInt()).isEqualTo(1);
        assertThat(data.get("size").asInt()).isEqualTo(10);
        assertThat(data.get("total").asLong()).isEqualTo(36);
        assertThat(data.get("hasMore").isBoolean()).isTrue();
        assertThat(data.get("hasMore").asBoolean()).isTrue();

        List<Long> ids = ids(data);
        assertThat(ids).hasSize(10);
        assertThat(new HashSet<>(ids)).hasSize(10);
        assertThat(ids).isSorted();
        assertThat(ids.get(0)).isEqualTo(101L);
    }

    @Test
    void recommendPagesCoverThirtySixDistinctProductsWithCorrectPaging() throws Exception {
        List<Long> allIds = new ArrayList<>();
        int[] expectedSizes = {10, 10, 10, 6};
        for (int page = 1; page <= 4; page++) {
            JsonNode data = getJson(get("/api/v1/products")
                    .param("section", "recommend")
                    .param("page", String.valueOf(page))
                    .param("size", "10"), 200).get("data");
            assertThat(data.get("page").asInt()).isEqualTo(page);
            assertThat(data.get("size").asInt()).isEqualTo(10);
            assertThat(data.get("total").asLong()).isEqualTo(36);
            assertThat(data.get("hasMore").asBoolean()).isEqualTo(page < 4);
            List<Long> ids = ids(data);
            assertThat(ids).hasSize(expectedSizes[page - 1]);
            assertThat(new HashSet<>(ids)).hasSize(expectedSizes[page - 1]);
            allIds.addAll(ids);
        }
        assertThat(allIds).hasSize(36);
        assertThat(new HashSet<>(allIds)).hasSize(36);
        List<Long> expectedIds = new ArrayList<>();
        for (long id = 101; id <= 136; id++) {
            expectedIds.add(id);
        }
        assertThat(allIds).containsExactlyElementsOf(expectedIds);

        JsonNode emptyPage = getJson(get("/api/v1/products")
                .param("section", "recommend")
                .param("page", "5")
                .param("size", "10"), 200).get("data");
        assertThat(emptyPage.get("items").isArray()).isTrue();
        assertThat(emptyPage.get("items")).isEmpty();
        assertThat(emptyPage.get("total").asLong()).isEqualTo(36);
        assertThat(emptyPage.get("hasMore").isBoolean()).isTrue();
        assertThat(emptyPage.get("hasMore").asBoolean()).isFalse();
    }

    @Test
    void product101AggregatesMultipleSkusAndUsesExpectedJsonShape() throws Exception {
        JsonNode data = getJson(get("/api/v1/products")
                .param("section", "recommend")
                .param("page", "1")
                .param("size", "10"), 200).get("data");
        JsonNode item = findItem(data, 101);
        assertThat(item).isNotNull();
        Set<String> fields = new HashSet<>();
        item.fieldNames().forEachRemaining(fields::add);
        assertThat(fields).containsExactlyInAnyOrder("id", "name", "minPriceCent", "coverUrl", "inStock");
        assertThat(item.get("id").isNumber()).isTrue();
        assertThat(item.get("name").asText()).isEqualTo("横线笔记本");
        assertThat(item.get("minPriceCent").isInt()).isTrue();
        assertThat(item.get("minPriceCent").asInt()).isEqualTo(350);
        assertThat(item.get("coverUrl").asText()).isEqualTo("/images/products/101-1.png");
        assertThat(item.get("inStock").isBoolean()).isTrue();
        assertThat(item.get("inStock").asBoolean()).isTrue();

        int occurrences = 0;
        for (int page = 1; page <= 4; page++) {
            JsonNode pageData = getJson(get("/api/v1/products")
                    .param("section", "recommend")
                    .param("page", String.valueOf(page))
                    .param("size", "10"), 200).get("data");
            for (JsonNode node : pageData.get("items")) {
                if (node.get("id").asLong() == 101) {
                    occurrences++;
                }
            }
        }
        assertThat(occurrences).isEqualTo(1);
    }

    @Test
    void outOfStockSkusDoNotLowerMinPriceWhenInStockSkuExists() throws Exception {
        jdbcTemplate.update("UPDATE product_skus SET stock = 0 WHERE product_id = 101");
        jdbcTemplate.update("UPDATE product_skus SET stock = 5 WHERE id = 10102");
        jdbcTemplate.update(
                "INSERT INTO product_skus (id, product_id, spec_name, price_cent, stock, status) "
                        + "VALUES (10199, 101, '限时缺货测试', 100, 0, 'ON_SALE')");

        JsonNode item = findItem(getJson(get("/api/v1/products")
                .param("section", "recommend")
                .param("page", "1")
                .param("size", "10"), 200).get("data"), 101);
        assertThat(item).isNotNull();
        assertThat(item.get("minPriceCent").asInt()).isEqualTo(450);
        assertThat(item.get("inStock").asBoolean()).isTrue();
    }

    @Test
    void allSkusOutOfStockStillShowsProductWithLowestListPrice() throws Exception {
        jdbcTemplate.update("UPDATE product_skus SET stock = 0 WHERE product_id = 101");

        JsonNode item = findItem(getJson(get("/api/v1/products")
                .param("section", "recommend")
                .param("page", "1")
                .param("size", "10"), 200).get("data"), 101);
        assertThat(item).isNotNull();
        assertThat(item.get("minPriceCent").asInt()).isEqualTo(350);
        assertThat(item.get("inStock").isBoolean()).isTrue();
        assertThat(item.get("inStock").asBoolean()).isFalse();
    }

    @Test
    void offShelfSkusAreExcludedFromPriceCalculation() throws Exception {
        jdbcTemplate.update("UPDATE product_skus SET status = 'OFF_SHELF' WHERE id = 10101");

        JsonNode item = findItem(getJson(get("/api/v1/products")
                .param("section", "recommend")
                .param("page", "1")
                .param("size", "10"), 200).get("data"), 101);
        assertThat(item).isNotNull();
        assertThat(item.get("minPriceCent").asInt()).isEqualTo(450);
        assertThat(item.get("inStock").asBoolean()).isTrue();
    }

    @Test
    void productWithoutAnyOnSaleSkuIsNotReturned() throws Exception {
        jdbcTemplate.update("UPDATE product_skus SET status = 'OFF_SHELF' WHERE product_id = 101");

        JsonNode data = getJson(get("/api/v1/products").param("size", "50"), 200).get("data");
        assertThat(data.get("total").asLong()).isEqualTo(35);
        assertThat(ids(data)).hasSize(35).doesNotContain(101L);
    }

    @Test
    void offShelfProductIsExcluded() throws Exception {
        jdbcTemplate.update("UPDATE products SET status = 'OFF_SHELF' WHERE id = 102");

        JsonNode data = getJson(get("/api/v1/products").param("size", "50"), 200).get("data");
        assertThat(data.get("total").asLong()).isEqualTo(35);
        assertThat(ids(data)).doesNotContain(102L);
    }

    @Test
    void productsInDisabledCategoryAreExcluded() throws Exception {
        jdbcTemplate.update("UPDATE categories SET enabled = 0 WHERE id = 6");

        JsonNode data = getJson(get("/api/v1/products").param("size", "50"), 200).get("data");
        assertThat(data.get("total").asLong()).isEqualTo(30);
        assertThat(ids(data)).doesNotContain(101L, 102L, 103L, 104L, 105L, 106L);
    }

    @Test
    void disabledOrUnknownSectionReturnsEmptyPage() throws Exception {
        jdbcTemplate.update("UPDATE sections SET enabled = 0 WHERE code = 'hot'");

        JsonNode disabled = getJson(get("/api/v1/products").param("section", "hot"), 200);
        assertThat(disabled.get("code").asText()).isEqualTo("OK");
        assertThat(disabled.get("message").asText()).isEqualTo("查询成功");
        JsonNode disabledData = disabled.get("data");
        assertThat(disabledData.get("items").isArray()).isTrue();
        assertThat(disabledData.get("items")).isEmpty();
        assertThat(disabledData.get("page").asInt()).isEqualTo(1);
        assertThat(disabledData.get("size").asInt()).isEqualTo(10);
        assertThat(disabledData.get("total").asLong()).isZero();
        assertThat(disabledData.get("hasMore").asBoolean()).isFalse();

        JsonNode unknown = getJson(get("/api/v1/products").param("section", "not-exists"), 200).get("data");
        assertThat(unknown.get("items").isArray()).isTrue();
        assertThat(unknown.get("items")).isEmpty();
        assertThat(unknown.get("total").asLong()).isZero();
        assertThat(unknown.get("hasMore").asBoolean()).isFalse();
    }

    @Test
    void specialHotAndBundleSectionsReturnCorrectOrder() throws Exception {
        assertSectionOrder("special", List.of(101L, 102L, 107L, 111L, 113L, 119L, 125L, 134L));
        assertSectionOrder("hot", List.of(103L, 107L, 109L, 114L, 115L, 122L, 127L, 133L));
        assertSectionOrder("bundle", List.of(104L, 105L, 119L, 123L, 128L, 135L));

        JsonNode specialPage = getJson(get("/api/v1/products")
                .param("section", "special")
                .param("page", "1")
                .param("size", "3"), 200).get("data");
        assertThat(ids(specialPage)).containsExactly(101L, 102L, 107L);
        assertThat(specialPage.get("total").asLong()).isEqualTo(8);
        assertThat(specialPage.get("hasMore").asBoolean()).isTrue();
    }

    @Test
    void invalidPageParametersReturn400Envelope() throws Exception {
        assertBadRequest("page", "0", "page");
        assertBadRequest("page", "-1", "page");
        assertBadRequest("page", "abc", "page");
        assertBadRequest("page", "2147483648", "page");
        assertBadRequest("page", "999999999999999999999999", "page");
    }

    @Test
    void invalidSizeParametersReturn400Envelope() throws Exception {
        assertBadRequest("size", "0", "size");
        assertBadRequest("size", "51", "size");
        assertBadRequest("size", "-1", "size");
        assertBadRequest("size", "abc", "size");
        assertBadRequest("size", "2147483648", "size");
    }

    @Test
    void hugePageNumbersDoNotOverflowOffset() throws Exception {
        JsonNode large = getJson(get("/api/v1/products")
                .param("page", "2147483647")
                .param("size", "50"), 200).get("data");
        assertThat(large.get("page").asInt()).isEqualTo(2147483647);
        assertThat(large.get("size").asInt()).isEqualTo(50);
        assertThat(large.get("total").asLong()).isEqualTo(36);
        assertThat(large.get("items")).isEmpty();
        assertThat(large.get("hasMore").asBoolean()).isFalse();

        JsonNode beyondIntProduct = getJson(get("/api/v1/products")
                .param("page", "178956971")
                .param("size", "50"), 200).get("data");
        assertThat(beyondIntProduct.get("total").asLong()).isEqualTo(36);
        assertThat(beyondIntProduct.get("items")).isEmpty();
        assertThat(beyondIntProduct.get("hasMore").asBoolean()).isFalse();
    }

    @Test
    void repeatedQueriesReturnStableOrdering() throws Exception {
        List<Long> first = ids(getJson(get("/api/v1/products")
                .param("section", "recommend")
                .param("page", "2")
                .param("size", "10"), 200).get("data"));
        List<Long> second = ids(getJson(get("/api/v1/products")
                .param("section", "recommend")
                .param("page", "2")
                .param("size", "10"), 200).get("data"));
        assertThat(first).containsExactly(111L, 112L, 113L, 114L, 115L, 116L, 117L, 118L, 119L, 120L);
        assertThat(second).containsExactlyElementsOf(first);
    }

    @Test
    void validImagesAreServedWithCorrectContentType() throws Exception {
        Path fixtureImage = Path.of("..", "fixtures", "images", "products", "101-1.png")
                .toAbsolutePath().normalize();
        byte[] expectedBytes = Files.readAllBytes(fixtureImage);

        MvcResult productImage = mockMvc.perform(get("/images/products/101-1.png"))
                .andExpect(status().isOk())
                .andReturn();
        assertThat(productImage.getResponse().getContentType()).startsWith("image/png");
        assertThat(productImage.getResponse().getContentAsByteArray()).isEqualTo(expectedBytes);

        mockMvc.perform(get("/images/categories/digital.png"))
                .andExpect(status().isOk());
        mockMvc.perform(get("/images/banners/banner-1.png"))
                .andExpect(status().isOk());
    }

    @Test
    void missingImagesReturn404() throws Exception {
        mockMvc.perform(get("/images/products/not-exists.png"))
                .andExpect(status().isNotFound());
        mockMvc.perform(get("/images/not-exists.png"))
                .andExpect(status().isNotFound());
    }

    @Test
    void staticResourceMappingDoesNotExposeNonImageFiles() throws Exception {
        mockMvc.perform(get("/images/manifest.csv"))
                .andExpect(status().isNotFound());
        mockMvc.perform(get("/images/products/../manifest.csv"))
                .andExpect(status().isNotFound());
        mockMvc.perform(get("/images/products/../../catalog.sql"))
                .andExpect(status().isNotFound());
    }

    @Test
    void healthEndpointStillWorks() throws Exception {
        JsonNode root = getJson(get("/api/v1/health"), 200);
        assertThat(root.get("code").asText()).isEqualTo("OK");
        assertThat(root.get("message").asText()).isEqualTo("服务正常");
        assertThat(root.get("data").get("status").asText()).isEqualTo("UP");
    }

    private void assertSectionOrder(String section, List<Long> expectedIds) throws Exception {
        JsonNode data = getJson(get("/api/v1/products")
                .param("section", section)
                .param("size", "50"), 200).get("data");
        assertThat(data.get("total").asLong()).isEqualTo(expectedIds.size());
        assertThat(data.get("hasMore").asBoolean()).isFalse();
        assertThat(ids(data)).containsExactlyElementsOf(expectedIds);
    }

    private void assertBadRequest(String paramName, String paramValue, String expectedField) throws Exception {
        MvcResult result = mockMvc.perform(get("/api/v1/products").param(paramName, paramValue))
                .andExpect(status().isBadRequest())
                .andReturn();
        assertThat(result.getResponse().getContentType()).contains("application/json");
        JsonNode root = objectMapper.readTree(
                result.getResponse().getContentAsString(StandardCharsets.UTF_8));
        assertThat(root.get("code").asText()).isEqualTo("VALIDATION_ERROR");
        assertThat(root.get("message").asText()).contains(expectedField);
        assertThat(root.get("data").isNull()).isTrue();
    }

    private JsonNode getJson(MockHttpServletRequestBuilder request, int expectedStatus) throws Exception {
        MvcResult result = mockMvc.perform(request)
                .andExpect(status().is(expectedStatus))
                .andReturn();
        return objectMapper.readTree(result.getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private JsonNode findItem(JsonNode pageData, long productId) {
        for (JsonNode item : pageData.get("items")) {
            if (item.get("id").asLong() == productId) {
                return item;
            }
        }
        return null;
    }

    private List<Long> ids(JsonNode pageData) {
        List<Long> ids = new ArrayList<>();
        for (JsonNode item : pageData.get("items")) {
            ids.add(item.get("id").asLong());
        }
        return ids;
    }
}
