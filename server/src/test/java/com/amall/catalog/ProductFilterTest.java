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
import java.util.List;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.core.io.ByteArrayResource;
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
class ProductFilterTest {

    @Autowired
    private MockMvc mockMvc;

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
    void priceSortAscAndDescAreNumericWithIdTieBreakerAndStablePaging() throws Exception {
        JsonNode asc = getData(get("/api/v1/products")
                .param("sort", "price_asc").param("size", "50"), 200);
        assertThat(asc.get("total").asLong()).isEqualTo(36);
        List<JsonNode> ascItems = items(asc);
        assertThat(ascItems).hasSize(36);
        for (int i = 0; i < ascItems.size(); i++) {
            if (i > 0) {
                JsonNode prev = ascItems.get(i - 1);
                JsonNode cur = ascItems.get(i);
                int prevPrice = prev.get("minPriceCent").asInt();
                int curPrice = cur.get("minPriceCent").asInt();
                assertThat(curPrice).isGreaterThanOrEqualTo(prevPrice);
                if (curPrice == prevPrice) {
                    assertThat(cur.get("id").asLong()).isGreaterThan(prev.get("id").asLong());
                }
            }
        }

        JsonNode desc = getData(get("/api/v1/products")
                .param("sort", "price_desc").param("size", "50"), 200);
        List<JsonNode> descItems = items(desc);
        assertThat(descItems).hasSize(36);
        for (int i = 0; i < descItems.size(); i++) {
            if (i > 0) {
                JsonNode prev = descItems.get(i - 1);
                JsonNode cur = descItems.get(i);
                int prevPrice = prev.get("minPriceCent").asInt();
                int curPrice = cur.get("minPriceCent").asInt();
                assertThat(curPrice).isLessThanOrEqualTo(prevPrice);
                if (curPrice == prevPrice) {
                    assertThat(cur.get("id").asLong()).isGreaterThan(prev.get("id").asLong());
                }
            }
        }

        JsonNode page1 = getData(get("/api/v1/products")
                .param("sort", "price_asc").param("page", "1").param("size", "10"), 200);
        JsonNode page2 = getData(get("/api/v1/products")
                .param("sort", "price_asc").param("page", "2").param("size", "10"), 200);
        assertThat(ids(page1)).hasSize(10);
        assertThat(ids(page2)).hasSize(10);
        assertThat(ids(page1)).doesNotContainAnyElementsOf(ids(page2));
        assertThat(ids(page1)).containsExactlyElementsOf(ids(asc).subList(0, 10));
        JsonNode repeated = getData(get("/api/v1/products")
                .param("sort", "price_asc").param("page", "1").param("size", "10"), 200);
        assertThat(ids(repeated)).containsExactlyElementsOf(ids(page1));
    }

    @Test
    void priceRangeFiltersByAggregatedMinPriceAndCombinesWithFilters() throws Exception {
        JsonNode range = getData(get("/api/v1/products")
                .param("minPriceCent", "1000")
                .param("maxPriceCent", "2000")
                .param("size", "50"), 200);
        List<JsonNode> rangeItems = items(range);
        assertThat(range.get("total").asLong()).isEqualTo(rangeItems.size()).isPositive();
        for (JsonNode item : rangeItems) {
            int price = item.get("minPriceCent").asInt();
            assertThat(price).isBetween(1000, 2000);
        }
        assertThat(ids(range)).doesNotContain(101L);

        JsonNode under1000 = getData(get("/api/v1/products")
                .param("maxPriceCent", "999").param("size", "50"), 200);
        assertThat(ids(under1000)).contains(101L);
        for (JsonNode item : items(under1000)) {
            assertThat(item.get("minPriceCent").asInt()).isLessThanOrEqualTo(999);
        }

        JsonNode combined = getData(get("/api/v1/products")
                .param("categoryId", "6")
                .param("sort", "price_desc")
                .param("minPriceCent", "350")
                .param("maxPriceCent", "1000")
                .param("size", "50"), 200);
        List<JsonNode> combinedItems = items(combined);
        assertThat(combinedItems).isNotEmpty();
        for (int i = 0; i < combinedItems.size(); i++) {
            JsonNode item = combinedItems.get(i);
            assertThat(item.get("minPriceCent").asInt()).isBetween(350, 1000);
            if (i > 0) {
                assertThat(item.get("minPriceCent").asInt())
                        .isLessThanOrEqualTo(combinedItems.get(i - 1).get("minPriceCent").asInt());
            }
        }
        assertThat(ids(combined)).contains(101L);
    }

    @Test
    void invalidSortAndPriceRangeParametersReturn400() throws Exception {
        assertBad(get("/api/v1/products").param("sort", "name_asc"));
        assertBad(get("/api/v1/products").param("minPriceCent", "-1"));
        assertBad(get("/api/v1/products").param("maxPriceCent", "-1"));
        assertBad(get("/api/v1/products").param("minPriceCent", "500").param("maxPriceCent", "400"));
        assertBad(get("/api/v1/products").param("minPriceCent", "abc"));
    }

    private void assertBad(MockHttpServletRequestBuilder request) throws Exception {
        JsonNode root = getJson(request, 400);
        assertThat(root.get("code").asText()).isEqualTo("VALIDATION_ERROR");
        assertThat(root.get("data").isNull()).isTrue();
    }

    private JsonNode getData(MockHttpServletRequestBuilder request, int expectedStatus) throws Exception {
        return getJson(request, expectedStatus).get("data");
    }

    private JsonNode getJson(MockHttpServletRequestBuilder request, int expectedStatus) throws Exception {
        MvcResult result = mockMvc.perform(request)
                .andExpect(status().is(expectedStatus))
                .andReturn();
        return objectMapper.readTree(result.getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    private List<JsonNode> items(JsonNode data) {
        List<JsonNode> items = new ArrayList<>();
        data.get("items").forEach(items::add);
        return items;
    }

    private List<Long> ids(JsonNode data) {
        return allIds(data);
    }

    private List<Long> allIds(JsonNode data) {
        List<Long> ids = new ArrayList<>();
        for (JsonNode item : data.get("items")) {
            ids.add(item.get("id").asLong());
        }
        return ids;
    }
}
