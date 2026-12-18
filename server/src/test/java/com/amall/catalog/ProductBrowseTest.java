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
class ProductBrowseTest {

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
    void chineseKeywordSearchFindsProduct101() throws Exception {
        JsonNode root = getJson(get("/api/v1/products").param("query", "笔记本"), 200);
        assertThat(root.get("code").asText()).isEqualTo("OK");
        JsonNode data = root.get("data");
        assertThat(data.get("total").asLong()).isEqualTo(1);
        assertThat(data.get("hasMore").asBoolean()).isFalse();
        List<Long> ids = ids(data);
        assertThat(ids).containsExactly(101L);
        JsonNode item = data.get("items").get(0);
        assertThat(item.get("name").asText()).isEqualTo("横线笔记本");
        assertThat(item.get("minPriceCent").asInt()).isEqualTo(350);
        assertThat(item.get("inStock").asBoolean()).isTrue();
        assertThat(item.get("coverUrl").asText()).isEqualTo("/images/products/101-1.png");
    }

    @Test
    void noMatchKeywordReturnsLegalEmptyPage() throws Exception {
        JsonNode data = getJson(get("/api/v1/products")
                .param("query", "不存在的商品名")
                .param("page", "2")
                .param("size", "5"), 200).get("data");
        assertThat(data.get("items").isArray()).isTrue();
        assertThat(data.get("items")).isEmpty();
        assertThat(data.get("page").asInt()).isEqualTo(2);
        assertThat(data.get("size").asInt()).isEqualTo(5);
        assertThat(data.get("total").asLong()).isZero();
        assertThat(data.get("hasMore").asBoolean()).isFalse();
    }

    @Test
    void blankQueryDoesNotFilterProducts() throws Exception {
        JsonNode data = getJson(get("/api/v1/products").param("query", "   "), 200).get("data");
        assertThat(data.get("total").asLong()).isEqualTo(36);
        assertThat(data.get("items")).hasSize(10);
    }

    @Test
    void categoryFilterPaginatesStablyWithConsistentTotal() throws Exception {
        JsonNode page1 = getJson(get("/api/v1/products")
                .param("categoryId", "6")
                .param("page", "1")
                .param("size", "4"), 200).get("data");
        assertThat(page1.get("total").asLong()).isEqualTo(6);
        assertThat(page1.get("hasMore").asBoolean()).isTrue();
        assertThat(ids(page1)).containsExactly(101L, 102L, 103L, 104L);

        JsonNode page2 = getJson(get("/api/v1/products")
                .param("categoryId", "6")
                .param("page", "2")
                .param("size", "4"), 200).get("data");
        assertThat(page2.get("total").asLong()).isEqualTo(6);
        assertThat(page2.get("hasMore").asBoolean()).isFalse();
        assertThat(ids(page2)).containsExactly(105L, 106L);

        JsonNode repeated = getJson(get("/api/v1/products")
                .param("categoryId", "6")
                .param("page", "1")
                .param("size", "4"), 200).get("data");
        assertThat(ids(repeated)).containsExactlyElementsOf(ids(page1));

        JsonNode unknown = getJson(get("/api/v1/products").param("categoryId", "9999"), 200).get("data");
        assertThat(unknown.get("items")).isEmpty();
        assertThat(unknown.get("total").asLong()).isZero();
        assertThat(unknown.get("hasMore").asBoolean()).isFalse();
    }

    @Test
    void filtersCanBeCombinedWithAndSemantics() throws Exception {
        JsonNode searchInCategory = getJson(get("/api/v1/products")
                .param("query", "笔记本")
                .param("categoryId", "6"), 200).get("data");
        assertThat(ids(searchInCategory)).containsExactly(101L);
        assertThat(searchInCategory.get("total").asLong()).isEqualTo(1);

        JsonNode searchWrongCategory = getJson(get("/api/v1/products")
                .param("query", "笔记本")
                .param("categoryId", "1"), 200).get("data");
        assertThat(searchWrongCategory.get("items")).isEmpty();
        assertThat(searchWrongCategory.get("total").asLong()).isZero();

        JsonNode specialInCategory = getJson(get("/api/v1/products")
                .param("section", "special")
                .param("categoryId", "6")
                .param("size", "50"), 200).get("data");
        assertThat(ids(specialInCategory)).containsExactly(101L, 102L);
        assertThat(specialInCategory.get("total").asLong()).isEqualTo(2);

        JsonNode hotWithKeyword = getJson(get("/api/v1/products")
                .param("section", "hot")
                .param("query", "无线"), 200).get("data");
        assertThat(ids(hotWithKeyword)).containsExactly(107L);
        assertThat(hotWithKeyword.get("total").asLong()).isEqualTo(1);
    }

    @Test
    void invalidCategoryIdReturnsValidationError() throws Exception {
        assertBadRequest(get("/api/v1/products").param("categoryId", "0"));
        assertBadRequest(get("/api/v1/products").param("categoryId", "-1"));
        assertBadRequest(get("/api/v1/products").param("categoryId", "abc"));
    }

    @Test
    void recommendPagingRemainsIntactAfterFilterExtensions() throws Exception {
        JsonNode page1 = getJson(get("/api/v1/products")
                .param("section", "recommend")
                .param("page", "1")
                .param("size", "10"), 200).get("data");
        assertThat(page1.get("total").asLong()).isEqualTo(36);
        assertThat(ids(page1)).hasSize(10);
        assertThat(ids(page1).get(0)).isEqualTo(101L);
        assertThat(ids(page1)).isSorted();

        JsonNode page4 = getJson(get("/api/v1/products")
                .param("section", "recommend")
                .param("page", "4")
                .param("size", "10"), 200).get("data");
        assertThat(page4.get("total").asLong()).isEqualTo(36);
        assertThat(ids(page4)).containsExactly(131L, 132L, 133L, 134L, 135L, 136L);
        assertThat(page4.get("hasMore").asBoolean()).isFalse();
    }

    @Test
    void detailReturnsProduct101WithImagesCategorySkusAndPriceRules() throws Exception {
        JsonNode root = getJson(get("/api/v1/products/101"), 200);
        assertThat(root.get("code").asText()).isEqualTo("OK");
        assertThat(root.get("message").asText()).isEqualTo("查询成功");
        JsonNode data = root.get("data");
        assertThat(data.get("id").asLong()).isEqualTo(101L);
        assertThat(data.get("categoryId").asLong()).isEqualTo(6L);
        assertThat(data.get("categoryName").asText()).isEqualTo("文具办公");
        assertThat(data.get("name").asText()).isEqualTo("横线笔记本");
        assertThat(data.get("description").asText()).contains("A5 规格横线内页笔记本");
        assertThat(data.get("coverUrl").asText()).isEqualTo("/images/products/101-1.png");
        assertThat(data.get("images").isArray()).isTrue();
        List<String> images = new ArrayList<>();
        data.get("images").forEach(node -> images.add(node.asText()));
        assertThat(images).containsExactly("/images/products/101-1.png", "/images/products/101-2.png");
        assertThat(data.get("minPriceCent").asInt()).isEqualTo(350);
        assertThat(data.get("inStock").asBoolean()).isTrue();

        JsonNode skus = data.get("skus");
        assertThat(skus.isArray()).isTrue();
        assertThat(skus).hasSize(3);
        assertSku(skus.get(0), 10101, "A5 单本", 350, 200, true);
        assertSku(skus.get(1), 10102, "B5 单本", 450, 150, true);
        assertSku(skus.get(2), 10103, "A5 三本装", 990, 80, true);
        Set<String> skuFields = new HashSet<>();
        skus.get(0).fieldNames().forEachRemaining(skuFields::add);
        assertThat(skuFields).containsExactlyInAnyOrder("id", "specName", "priceCent", "stock", "inStock");
    }

    @Test
    void detailUnknownProductReturns404NotFound() throws Exception {
        JsonNode root = getJson(get("/api/v1/products/999999"), 404);
        assertThat(root.get("code").asText()).isEqualTo("NOT_FOUND");
        assertThat(root.get("message").asText()).isEqualTo("商品不存在");
        assertThat(root.get("data").isNull()).isTrue();
    }

    @Test
    void detailOffShelfProductReturnsDedicatedError() throws Exception {
        jdbcTemplate.update("UPDATE products SET status = 'OFF_SHELF' WHERE id = 101");
        JsonNode root = getJson(get("/api/v1/products/101"), 404);
        assertThat(root.get("code").asText()).isEqualTo("PRODUCT_OFF_SHELF");
        assertThat(root.get("message").asText()).isEqualTo("商品已下架");
        assertThat(root.get("data").isNull()).isTrue();
    }

    @Test
    void detailDisabledCategoryOrNoOnSaleSkuReturnsUnavailable() throws Exception {
        jdbcTemplate.update("UPDATE categories SET enabled = 0 WHERE id = 6");
        JsonNode disabledCategory = getJson(get("/api/v1/products/101"), 404);
        assertThat(disabledCategory.get("code").asText()).isEqualTo("PRODUCT_UNAVAILABLE");
        assertThat(disabledCategory.get("data").isNull()).isTrue();

        jdbcTemplate.update("UPDATE categories SET enabled = 1 WHERE id = 6");
        jdbcTemplate.update("UPDATE product_skus SET status = 'OFF_SHELF' WHERE product_id = 101");
        JsonNode noSku = getJson(get("/api/v1/products/101"), 404);
        assertThat(noSku.get("code").asText()).isEqualTo("PRODUCT_UNAVAILABLE");
        assertThat(noSku.get("data").isNull()).isTrue();
    }

    @Test
    void detailAllSkusOutOfStockStillReturnsProductWithUnavailableStock() throws Exception {
        jdbcTemplate.update("UPDATE product_skus SET stock = 0 WHERE product_id = 101");
        JsonNode root = getJson(get("/api/v1/products/101"), 200);
        JsonNode data = root.get("data");
        assertThat(data.get("minPriceCent").asInt()).isEqualTo(350);
        assertThat(data.get("inStock").asBoolean()).isFalse();
        assertThat(data.get("skus")).hasSize(3);
        for (JsonNode sku : data.get("skus")) {
            assertThat(sku.get("stock").asInt()).isZero();
            assertThat(sku.get("inStock").asBoolean()).isFalse();
        }
    }

    @Test
    void detailExcludesOffShelfSkusAndUsesLowestInStockPrice() throws Exception {
        jdbcTemplate.update("UPDATE product_skus SET stock = 0 WHERE product_id = 101");
        jdbcTemplate.update("UPDATE product_skus SET status = 'OFF_SHELF' WHERE id = 10101");
        jdbcTemplate.update("UPDATE product_skus SET stock = 8 WHERE id = 10103");
        JsonNode data = getJson(get("/api/v1/products/101"), 200).get("data");
        assertThat(data.get("minPriceCent").asInt()).isEqualTo(990);
        assertThat(data.get("inStock").asBoolean()).isTrue();
        assertThat(data.get("skus")).hasSize(2);
        assertThat(data.get("skus").get(0).get("id").asLong()).isEqualTo(10102L);
        assertThat(data.get("skus").get(1).get("id").asLong()).isEqualTo(10103L);
    }

    @Test
    void detailInvalidIdReturnsValidationError() throws Exception {
        assertBadRequest(get("/api/v1/products/0"));
        assertBadRequest(get("/api/v1/products/-1"));
        assertBadRequest(get("/api/v1/products/abc"));
    }

    private void assertSku(
            JsonNode sku, long id, String specName, int priceCent, int stock, boolean inStock) {
        assertThat(sku.get("id").asLong()).isEqualTo(id);
        assertThat(sku.get("specName").asText()).isEqualTo(specName);
        assertThat(sku.get("priceCent").isInt()).isTrue();
        assertThat(sku.get("priceCent").asInt()).isEqualTo(priceCent);
        assertThat(sku.get("stock").asInt()).isEqualTo(stock);
        assertThat(sku.get("inStock").isBoolean()).isTrue();
        assertThat(sku.get("inStock").asBoolean()).isEqualTo(inStock);
    }

    private void assertBadRequest(MockHttpServletRequestBuilder request) throws Exception {
        MvcResult result = mockMvc.perform(request)
                .andExpect(status().isBadRequest())
                .andReturn();
        assertThat(result.getResponse().getContentType()).contains("application/json");
        JsonNode root = objectMapper.readTree(
                result.getResponse().getContentAsString(StandardCharsets.UTF_8));
        assertThat(root.get("code").asText()).isEqualTo("VALIDATION_ERROR");
        assertThat(root.get("message").asText()).isNotBlank();
        assertThat(root.get("data").isNull()).isTrue();
    }

    private JsonNode getJson(MockHttpServletRequestBuilder request, int expectedStatus) throws Exception {
        MvcResult result = mockMvc.perform(request)
                .andExpect(status().is(expectedStatus))
                .andReturn();
        return objectMapper.readTree(result.getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private List<Long> ids(JsonNode pageData) {
        List<Long> ids = new ArrayList<>();
        for (JsonNode item : pageData.get("items")) {
            ids.add(item.get("id").asLong());
        }
        return ids;
    }
}
