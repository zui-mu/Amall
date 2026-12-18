package com.amall.home;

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
import java.util.Map;
import java.util.Properties;
import java.util.Set;
import javax.sql.DataSource;
import org.apache.ibatis.executor.Executor;
import org.apache.ibatis.mapping.MappedStatement;
import org.apache.ibatis.plugin.Interceptor;
import org.apache.ibatis.plugin.Intercepts;
import org.apache.ibatis.plugin.Invocation;
import org.apache.ibatis.plugin.Plugin;
import org.apache.ibatis.plugin.Signature;
import org.apache.ibatis.session.ResultHandler;
import org.apache.ibatis.session.RowBounds;
import org.mybatis.spring.SqlSessionTemplate;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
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
@Import(HomeQueryTest.QueryCountConfig.class)
class HomeQueryTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @Autowired
    private DataSource dataSource;

    @Autowired
    private QueryCountingInterceptor queryCounter;

    @Autowired
    private SqlSessionTemplate sqlSessionTemplate;

    private final ObjectMapper objectMapper = new ObjectMapper();

    @TestConfiguration(proxyBeanMethods = false)
    static class QueryCountConfig {

        @Bean
        QueryCountingInterceptor queryCountingInterceptor() {
            return new QueryCountingInterceptor();
        }
    }

    @Intercepts({
            @Signature(
                    type = Executor.class,
                    method = "query",
                    args = {MappedStatement.class, Object.class, RowBounds.class, ResultHandler.class})
    })
    static class QueryCountingInterceptor implements Interceptor {

        private final List<String> statementIds = new ArrayList<>();

        void clear() {
            statementIds.clear();
        }

        List<String> statementIds() {
            return List.copyOf(statementIds);
        }

        @Override
        public Object intercept(Invocation invocation) throws Throwable {
            MappedStatement statement = (MappedStatement) invocation.getArgs()[0];
            synchronized (statementIds) {
                statementIds.add(statement.getId());
            }
            return invocation.proceed();
        }

        @Override
        public Object plugin(Object target) {
            return Plugin.wrap(target, this);
        }

        @Override
        public void setProperties(Properties properties) {
        }
    }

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
    void bannersReturnEnabledRowsWithStableOrderAndCorrectTargets() throws Exception {
        MvcResult result = mockMvc.perform(get("/api/v1/home/banners"))
                .andExpect(status().isOk())
                .andReturn();
        assertThat(result.getResponse().getContentType()).contains("application/json");
        JsonNode root = objectMapper.readTree(
                result.getResponse().getContentAsString(StandardCharsets.UTF_8));
        assertThat(root.get("code").asText()).isEqualTo("OK");
        assertThat(root.get("message").asText()).isEqualTo("成功");
        JsonNode data = root.get("data");
        assertThat(data.isArray()).isTrue();
        assertThat(data).hasSize(3);
        assertThat(ids(data)).containsExactly(1L, 2L, 3L);

        for (JsonNode banner : data) {
            Set<String> fields = new HashSet<>();
            banner.fieldNames().forEachRemaining(fields::add);
            assertThat(fields).containsExactlyInAnyOrder(
                    "id", "imageUrl", "targetType", "targetId", "sortOrder");
            assertThat(banner.get("id").isIntegralNumber()).isTrue();
            assertThat(banner.get("imageUrl").isTextual()).isTrue();
            assertThat(banner.get("targetType").isTextual()).isTrue();
            assertThat(banner.get("targetId").isIntegralNumber()).isTrue();
            assertThat(banner.get("sortOrder").isIntegralNumber()).isTrue();
        }

        JsonNode first = data.get(0);
        assertThat(first.get("imageUrl").asText()).isEqualTo("/images/banners/banner-1.png");
        assertThat(first.get("targetType").asText()).isEqualTo("PRODUCT");
        assertThat(first.get("targetId").asLong()).isEqualTo(101L);
        assertThat(first.get("sortOrder").asInt()).isEqualTo(1);

        JsonNode second = data.get(1);
        assertThat(second.get("imageUrl").asText()).isEqualTo("/images/banners/banner-2.png");
        assertThat(second.get("targetType").asText()).isEqualTo("SECTION");
        assertThat(second.get("targetId").asLong()).isEqualTo(1L);
        assertThat(second.get("sortOrder").asInt()).isEqualTo(2);

        JsonNode third = data.get(2);
        assertThat(third.get("imageUrl").asText()).isEqualTo("/images/banners/banner-3.png");
        assertThat(third.get("targetType").asText()).isEqualTo("SECTION");
        assertThat(third.get("targetId").asLong()).isEqualTo(3L);
        assertThat(third.get("sortOrder").asInt()).isEqualTo(3);

        List<Long> repeated = ids(getJson(get("/api/v1/home/banners"), 200).get("data"));
        assertThat(repeated).containsExactly(1L, 2L, 3L);
    }

    @Test
    void disabledBannersAreExcludedAndEqualSortUsesIdAscending() throws Exception {
        jdbcTemplate.update("UPDATE banners SET enabled = 0 WHERE id = 2");
        assertThat(ids(getJson(get("/api/v1/home/banners"), 200).get("data")))
                .containsExactly(1L, 3L);

        jdbcTemplate.update("UPDATE banners SET enabled = 1, sort_order = 5 WHERE id IN (1, 2)");
        jdbcTemplate.update("UPDATE banners SET sort_order = 1 WHERE id = 3");
        assertThat(ids(getJson(get("/api/v1/home/banners"), 200).get("data")))
                .containsExactly(3L, 1L, 2L);
    }

    @Test
    void bannersWithInvalidTargetsAreExcludedButBlankImageIsPreserved() throws Exception {
        jdbcTemplate.update("UPDATE products SET status = 'OFF_SHELF' WHERE id = 101");
        assertThat(ids(getJson(get("/api/v1/home/banners"), 200).get("data")))
                .containsExactly(2L, 3L);

        jdbcTemplate.update("UPDATE products SET status = 'ON_SALE' WHERE id = 101");
        jdbcTemplate.update("UPDATE banners SET image_url = '' WHERE id = 1");
        JsonNode first = getJson(get("/api/v1/home/banners"), 200).get("data").get(0);
        assertThat(first.get("id").asLong()).isEqualTo(1L);
        assertThat(first.get("imageUrl").isTextual()).isTrue();
        assertThat(first.get("imageUrl").asText()).isEmpty();

        jdbcTemplate.update("UPDATE banners SET target_type = 'PRODUCT', target_id = 999999 WHERE id = 1");
        assertThat(ids(getJson(get("/api/v1/home/banners"), 200).get("data")))
                .containsExactly(2L, 3L);

        jdbcTemplate.update("UPDATE banners SET target_type = 'SECTION', target_id = 1 WHERE id = 1");
        jdbcTemplate.update("UPDATE sections SET enabled = 0 WHERE id = 1");
        assertThat(ids(getJson(get("/api/v1/home/banners"), 200).get("data")))
                .containsExactly(3L);

        jdbcTemplate.update("UPDATE sections SET enabled = 1 WHERE id = 1");
        jdbcTemplate.update("UPDATE banners SET target_type = 'SECTION', target_id = 999 WHERE id = 1");
        assertThat(ids(getJson(get("/api/v1/home/banners"), 200).get("data")))
                .containsExactly(2L, 3L);

        jdbcTemplate.update("UPDATE banners SET target_type = 'PRODUCT', target_id = 101 WHERE id = 1");
        jdbcTemplate.update("UPDATE categories SET enabled = 0 WHERE id = 6");
        assertThat(ids(getJson(get("/api/v1/home/banners"), 200).get("data")))
                .containsExactly(2L, 3L);
    }

    @Test
    void categoriesReturnEnabledRowsInStableOrder() throws Exception {
        MvcResult result = mockMvc.perform(get("/api/v1/categories"))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode root = objectMapper.readTree(
                result.getResponse().getContentAsString(StandardCharsets.UTF_8));
        assertThat(root.get("code").asText()).isEqualTo("OK");
        assertThat(root.get("message").asText()).isEqualTo("成功");
        JsonNode data = root.get("data");
        assertThat(data.isArray()).isTrue();
        assertThat(data).hasSize(6);
        assertThat(ids(data)).containsExactly(1L, 2L, 3L, 4L, 5L, 6L);
        List<String> names = new ArrayList<>();
        List<String> icons = new ArrayList<>();
        for (JsonNode category : data) {
            Set<String> fields = new HashSet<>();
            category.fieldNames().forEachRemaining(fields::add);
            assertThat(fields).containsExactlyInAnyOrder("id", "name", "iconUrl", "sortOrder");
            assertThat(category.get("id").isIntegralNumber()).isTrue();
            assertThat(category.get("name").isTextual()).isTrue();
            assertThat(category.get("iconUrl").isTextual()).isTrue();
            assertThat(category.get("sortOrder").isIntegralNumber()).isTrue();
            names.add(category.get("name").asText());
            icons.add(category.get("iconUrl").asText());
        }
        assertThat(names).containsExactly(
                "数码电子", "服饰鞋包", "家居生活", "食品饮料", "美妆个护", "文具办公");
        assertThat(icons).containsExactly(
                "/images/categories/digital.png",
                "/images/categories/apparel.png",
                "/images/categories/home.png",
                "/images/categories/food.png",
                "/images/categories/beauty.png",
                "/images/categories/stationery.png");

        jdbcTemplate.update("UPDATE categories SET enabled = 0 WHERE id = 2");
        assertThat(ids(getJson(get("/api/v1/categories"), 200).get("data")))
                .containsExactly(1L, 3L, 4L, 5L, 6L);

        jdbcTemplate.update("UPDATE categories SET enabled = 1 WHERE id = 2");
        jdbcTemplate.update("UPDATE categories SET sort_order = 10 WHERE id IN (1, 2)");
        jdbcTemplate.update("UPDATE categories SET sort_order = 0 WHERE id = 3");
        assertThat(ids(getJson(get("/api/v1/categories"), 200).get("data")))
                .containsExactly(3L, 4L, 5L, 6L, 1L, 2L);
    }

    @Test
    void homeSectionsReturnOnlyThreeSectionsWithExpectedOrderCountsAndProducts() throws Exception {
        JsonNode data = getJson(get("/api/v1/home/sections"), 200).get("data");
        assertThat(data.isArray()).isTrue();
        assertThat(data).hasSize(3);
        assertThat(codes(data)).containsExactly("special", "hot", "bundle");

        assertSection(data.get(0), 1L, "special", "特惠推荐", 1,
                List.of(101L, 102L, 107L, 111L, 113L, 119L, 125L, 134L));
        assertSection(data.get(1), 2L, "hot", "爆款推荐", 2,
                List.of(103L, 107L, 109L, 114L, 115L, 122L, 127L, 133L));
        assertSection(data.get(2), 3L, "bundle", "一站买全", 3,
                List.of(104L, 105L, 119L, 123L, 128L, 135L));

        JsonNode special = sectionByCode(data, "special");
        JsonNode product101 = findProduct(special, 101L);
        assertThat(product101).isNotNull();
        Set<String> fields = new HashSet<>();
        product101.fieldNames().forEachRemaining(fields::add);
        assertThat(fields).containsExactlyInAnyOrder("id", "name", "minPriceCent", "coverUrl", "inStock");
        assertThat(product101.get("name").asText()).isEqualTo("横线笔记本");
        assertThat(product101.get("minPriceCent").isInt()).isTrue();
        assertThat(product101.get("minPriceCent").asInt()).isEqualTo(350);
        assertThat(product101.get("coverUrl").asText()).isEqualTo("/images/products/101-1.png");
        assertThat(product101.get("inStock").isBoolean()).isTrue();
        assertThat(product101.get("inStock").asBoolean()).isTrue();

        assertThat(findProduct(sectionByCode(data, "special"), 107L)).isNotNull();
        assertThat(findProduct(sectionByCode(data, "hot"), 107L)).isNotNull();
        assertThat(findProduct(sectionByCode(data, "special"), 119L)).isNotNull();
        assertThat(findProduct(sectionByCode(data, "bundle"), 119L)).isNotNull();
    }

    @Test
    void sectionsRespectProductVisibilitySortingAndStockRules() throws Exception {
        jdbcTemplate.update("UPDATE products SET status = 'OFF_SHELF' WHERE id = 102");
        JsonNode specialAfterOffShelf = sectionByCode(getJson(get("/api/v1/home/sections"), 200).get("data"), "special");
        assertThat(ids(specialAfterOffShelf.get("products")))
                .containsExactly(101L, 107L, 111L, 113L, 119L, 125L, 134L);

        jdbcTemplate.update("UPDATE products SET status = 'ON_SALE' WHERE id = 102");
        jdbcTemplate.update("UPDATE product_skus SET stock = 0 WHERE product_id = 101");
        JsonNode specialAllOut = sectionByCode(getJson(get("/api/v1/home/sections"), 200).get("data"), "special");
        JsonNode product101AllOut = findProduct(specialAllOut, 101L);
        assertThat(product101AllOut).isNotNull();
        assertThat(product101AllOut.get("minPriceCent").asInt()).isEqualTo(350);
        assertThat(product101AllOut.get("inStock").isBoolean()).isTrue();
        assertThat(product101AllOut.get("inStock").asBoolean()).isFalse();

        jdbcTemplate.update("UPDATE product_skus SET stock = 5 WHERE id = 10102");
        JsonNode product101Mixed = findProduct(sectionByCode(getJson(get("/api/v1/home/sections"), 200).get("data"), "special"), 101L);
        assertThat(product101Mixed.get("minPriceCent").asInt()).isEqualTo(450);
        assertThat(product101Mixed.get("inStock").asBoolean()).isTrue();

        jdbcTemplate.update("UPDATE sections SET enabled = 0 WHERE code = 'hot'");
        JsonNode sectionsWithHotDisabled = getJson(get("/api/v1/home/sections"), 200).get("data");
        assertThat(codes(sectionsWithHotDisabled)).containsExactly("special", "bundle");
    }

    @Test
    void emptySectionWithNoProductsStillReturnedWithEmptyArray() throws Exception {
        jdbcTemplate.update("DELETE FROM section_products WHERE section_id = 3");
        JsonNode data = getJson(get("/api/v1/home/sections"), 200).get("data");
        assertThat(data).hasSize(3);
        JsonNode bundle = sectionByCode(data, "bundle");
        assertThat(bundle).isNotNull();
        assertThat(bundle.get("products").isArray()).isTrue();
        assertThat(bundle.get("products")).isEmpty();
    }

    @Test
    void emptyHomeDataReturnsEmptyArraysNotNull() throws Exception {
        jdbcTemplate.update("UPDATE banners SET enabled = 0");
        jdbcTemplate.update("UPDATE categories SET enabled = 0");
        jdbcTemplate.update("UPDATE sections SET enabled = 0");
        for (String path : List.of("/api/v1/home/banners", "/api/v1/categories", "/api/v1/home/sections")) {
            JsonNode root = getJson(get(path), 200);
            assertThat(root.get("code").asText()).isEqualTo("OK");
            assertThat(root.get("message").asText()).isEqualTo("成功");
            JsonNode data = root.get("data");
            assertThat(data.isArray()).isTrue();
            assertThat(data).isEmpty();
        }
    }

    @Test
    void blankImagePathsAreReturnedAsEmptyStringsWithoutDroppingData() throws Exception {
        jdbcTemplate.update("UPDATE banners SET image_url = '' WHERE id = 1");
        jdbcTemplate.update("UPDATE categories SET icon_url = '' WHERE id = 2");
        jdbcTemplate.update("UPDATE products SET cover_url = '' WHERE id = 101");

        JsonNode banners = getJson(get("/api/v1/home/banners"), 200).get("data");
        assertThat(banners).hasSize(3);
        assertThat(banners.get(0).get("imageUrl").asText()).isEmpty();

        JsonNode categories = getJson(get("/api/v1/categories"), 200).get("data");
        assertThat(categories).hasSize(6);
        assertThat(categories.get(1).get("iconUrl").asText()).isEmpty();

        JsonNode special = sectionByCode(getJson(get("/api/v1/home/sections"), 200).get("data"), "special");
        JsonNode product101 = findProduct(special, 101L);
        assertThat(product101).isNotNull();
        assertThat(product101.get("coverUrl").isTextual()).isTrue();
        assertThat(product101.get("coverUrl").asText()).isEmpty();
    }

    @Test
    void homeSectionProductsMatchProductQueryResultsForAllThreeSections() throws Exception {
        JsonNode sections = getJson(get("/api/v1/home/sections"), 200).get("data");
        for (JsonNode section : sections) {
            String code = section.get("code").asText();
            JsonNode page = getJson(get("/api/v1/products")
                    .param("section", code)
                    .param("page", "1")
                    .param("size", "50"), 200).get("data");
            assertThat(page.get("items")).isEqualTo(section.get("products"));
        }
    }

    @Test
    void existingHealthAndProductEndpointsContinueToWork() throws Exception {
        JsonNode health = getJson(get("/api/v1/health"), 200);
        assertThat(health.get("code").asText()).isEqualTo("OK");
        assertThat(health.get("message").asText()).isEqualTo("服务正常");
        assertThat(health.get("data").get("status").asText()).isEqualTo("UP");

        JsonNode products = getJson(get("/api/v1/products")
                .param("section", "recommend")
                .param("page", "1")
                .param("size", "10"), 200).get("data");
        assertThat(products.get("total").asLong()).isEqualTo(36);
        assertThat(products.get("items")).hasSize(10);
        JsonNode product101 = findProductInItems(products.get("items"), 101L);
        assertThat(product101).isNotNull();
        assertThat(product101.get("minPriceCent").asInt()).isEqualTo(350);
        assertThat(product101.get("inStock").asBoolean()).isTrue();
    }

    @Test
    void sharedContractFixturesMatchActualApiResponses() throws Exception {
        Map<String, String> paths = Map.of(
                "banners", "/api/v1/home/banners",
                "categories", "/api/v1/categories",
                "sections", "/api/v1/home/sections");
        for (Map.Entry<String, String> entry : paths.entrySet()) {
            Path fixture = Path.of("..", "fixtures", "api", "home", entry.getKey() + ".json")
                    .toAbsolutePath().normalize();
            assertThat(Files.isRegularFile(fixture)).as("shared fixture %s", fixture).isTrue();
            JsonNode expected = objectMapper.readTree(Files.readString(fixture, StandardCharsets.UTF_8));
            JsonNode actual = getJson(get(entry.getValue()), 200);
            assertThat(actual).isEqualTo(expected);
        }
    }

    @Test
    void queryCountsStayFixedAndDoNotGrowWithSectionsOrProducts() throws Exception {
        queryCounter.clear();
        getJson(get("/api/v1/home/banners"), 200);
        assertThat(queryCounter.statementIds()).containsExactly(
                "com.amall.home.HomeMapper.selectEnabledBanners");

        queryCounter.clear();
        getJson(get("/api/v1/categories"), 200);
        assertThat(queryCounter.statementIds()).containsExactly(
                "com.amall.home.HomeMapper.selectEnabledCategories");

        queryCounter.clear();
        JsonNode sections = getJson(get("/api/v1/home/sections"), 200).get("data");
        assertThat(sections).hasSize(3);
        assertThat(queryCounter.statementIds()).containsExactly(
                "com.amall.home.HomeMapper.selectEnabledHomeSections",
                "com.amall.home.HomeMapper.selectSectionProducts");
    }

    private void assertSection(
            JsonNode section,
            long id,
            String code,
            String name,
            int sortOrder,
            List<Long> expectedProductIds) {
        Set<String> fields = new HashSet<>();
        section.fieldNames().forEachRemaining(fields::add);
        assertThat(fields).containsExactlyInAnyOrder("id", "code", "name", "sortOrder", "products");
        assertThat(section.get("id").asLong()).isEqualTo(id);
        assertThat(section.get("code").asText()).isEqualTo(code);
        assertThat(section.get("name").asText()).isEqualTo(name);
        assertThat(section.get("sortOrder").asInt()).isEqualTo(sortOrder);
        JsonNode products = section.get("products");
        assertThat(products.isArray()).isTrue();
        List<Long> productIds = ids(products);
        assertThat(productIds).containsExactlyElementsOf(expectedProductIds);
        assertThat(productIds).hasSize(expectedProductIds.size());
        assertThat(new HashSet<>(productIds)).hasSize(expectedProductIds.size());
    }

    private JsonNode sectionByCode(JsonNode sections, String code) {
        for (JsonNode section : sections) {
            if (code.equals(section.get("code").asText())) {
                return section;
            }
        }
        return null;
    }

    private List<String> codes(JsonNode sections) {
        List<String> codes = new ArrayList<>();
        for (JsonNode section : sections) {
            codes.add(section.get("code").asText());
        }
        return codes;
    }

    private JsonNode findProduct(JsonNode section, long productId) {
        return findProductInItems(section.get("products"), productId);
    }

    private JsonNode findProductInItems(JsonNode items, long productId) {
        for (JsonNode item : items) {
            if (item.get("id").asLong() == productId) {
                return item;
            }
        }
        return null;
    }

    private List<Long> ids(JsonNode array) {
        List<Long> ids = new ArrayList<>();
        for (JsonNode item : array) {
            ids.add(item.get("id").asLong());
        }
        return ids;
    }

    private JsonNode getJson(MockHttpServletRequestBuilder request, int expectedStatus) throws Exception {
        sqlSessionTemplate.clearCache();
        MvcResult result = mockMvc.perform(request)
                .andExpect(status().is(expectedStatus))
                .andReturn();
        return objectMapper.readTree(result.getResponse().getContentAsString(StandardCharsets.UTF_8));
    }
}
