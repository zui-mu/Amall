package com.amall.catalog;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import javax.sql.DataSource;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestInstance;
import org.junit.jupiter.api.TestMethodOrder;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.core.io.FileSystemResource;
import org.springframework.dao.DataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import org.springframework.test.context.ActiveProfiles;

@SpringBootTest
@ActiveProfiles("test")
@TestInstance(TestInstance.Lifecycle.PER_CLASS)
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class CatalogSchemaTest {

    private static final List<String> BUSINESS_TABLES = List.of(
            "categories", "products", "product_skus", "banners", "sections", "section_products",
            "cart_items", "addresses", "orders", "order_items");

    @Autowired
    private DataSource dataSource;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @Value("${spring.datasource.url}")
    private String datasourceUrl;

    private final ObjectMapper objectMapper = new ObjectMapper();

    @Test
    @Order(1)
    void isolatedTestDatabaseAndFlywayMigrationIsIdempotent() throws Exception {
        assertThat(datasourceUrl).contains("/amall_test").doesNotContain("/amall_dev");
        assertThat(jdbcTemplate.queryForObject("SELECT DATABASE()", String.class)).isEqualTo("amall_test");
        assertThat(jdbcTemplate.queryForObject("SELECT SUBSTRING_INDEX(USER(), '@', 1)", String.class))
                .isEqualTo("amall_test_user");

        Integer devPrivileges = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM information_schema.SCHEMA_PRIVILEGES "
                        + "WHERE TABLE_SCHEMA = 'amall_dev' AND GRANTEE LIKE '%amall_test_user%'",
                Integer.class);
        assertThat(devPrivileges).isZero();
        Integer testPrivileges = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM information_schema.SCHEMA_PRIVILEGES "
                        + "WHERE TABLE_SCHEMA = 'amall_test' AND GRANTEE LIKE '%amall_test_user%'",
                Integer.class);
        assertThat(testPrivileges).isPositive();

        try (Connection connection = dataSource.getConnection();
                Statement statement = connection.createStatement()) {
            assertThatThrownBy(() -> statement.executeQuery("SELECT COUNT(*) FROM amall_dev.categories"))
                    .isInstanceOf(SQLException.class)
                    .hasMessageContaining("denied");
        }

        Flyway flyway = Flyway.configure()
                .dataSource(dataSource)
                .locations("classpath:db/migration")
                .cleanDisabled(false)
                .load();

        flyway.clean();
        flyway.migrate();
        assertThat(flyway.info().applied()).hasSize(5);
        assertThat(flyway.info().applied()[0].getVersion().getVersion()).isEqualTo("1");
        assertThat(flyway.info().applied()[1].getVersion().getVersion()).isEqualTo("2");
        assertThat(flyway.info().applied()[2].getVersion().getVersion()).isEqualTo("3");
        assertThat(flyway.info().applied()[3].getVersion().getVersion()).isEqualTo("4");
        assertThat(flyway.info().applied()[4].getVersion().getVersion()).isEqualTo("5");
        assertThat(businessTables()).containsExactlyInAnyOrderElementsOf(BUSINESS_TABLES);
        assertThat(count("SELECT COUNT(*) FROM users")).isEqualTo(2);
        assertThat(count("SELECT COUNT(*) FROM user_sessions")).isZero();
        assertThat(count("SELECT COUNT(*) FROM cart_items")).isZero();
        assertThat(count("SELECT COUNT(*) FROM addresses")).isZero();
        assertThat(count("SELECT COUNT(*) FROM orders")).isZero();
        assertThat(count("SELECT COUNT(*) FROM order_items")).isZero();

        flyway.migrate();
        assertThat(flyway.info().applied()).hasSize(5);
        assertThat(flyway.info().pending()).isEmpty();
        assertThat(businessTables()).containsExactlyInAnyOrderElementsOf(BUSINESS_TABLES);
    }

    @Test
    @Order(2)
    void fixtureImportIsRepeatableAndDataBaselineMatches() {
        importFixture();
        assertBaselineCounts();
        assertProduct101Price();
        assertRecommendContainsAllProducts();
        assertEveryProductHasSku();

        importFixture();
        assertBaselineCounts();
        assertRecommendContainsAllProducts();
    }

    @Test
    @Order(3)
    void negativeStockAndPriceAreRejected() {
        int skuCountBefore = count("SELECT COUNT(*) FROM product_skus");

        assertThatThrownBy(() -> jdbcTemplate.update(
                "INSERT INTO product_skus (product_id, spec_name, price_cent, stock) VALUES (?, ?, ?, ?)",
                101, "负数库存测试", 100, -1))
                .isInstanceOf(DataAccessException.class)
                .hasMessageContaining("chk_product_skus_stock");

        assertThatThrownBy(() -> jdbcTemplate.update(
                "INSERT INTO product_skus (product_id, spec_name, price_cent, stock) VALUES (?, ?, ?, ?)",
                101, "负数价格测试", -1, 10))
                .isInstanceOf(DataAccessException.class)
                .hasMessageContaining("chk_product_skus_price_cent");

        assertThat(count("SELECT COUNT(*) FROM product_skus")).isEqualTo(skuCountBefore);
    }

    @Test
    @Order(4)
    void duplicateSectionProductAndInvalidForeignKeysAreRejected() {
        Map<String, Object> existingRelation = jdbcTemplate.queryForMap(
                "SELECT section_id, product_id FROM section_products ORDER BY section_id, product_id LIMIT 1");
        assertThatThrownBy(() -> jdbcTemplate.update(
                "INSERT INTO section_products (section_id, product_id, sort_order) VALUES (?, ?, ?)",
                existingRelation.get("section_id"), existingRelation.get("product_id"), 99))
                .isInstanceOf(DataAccessException.class)
                .hasMessageContaining("Duplicate entry");

        int productCountBefore = count("SELECT COUNT(*) FROM products");
        assertThatThrownBy(() -> jdbcTemplate.update(
                "INSERT INTO products (category_id, name, cover_url, images, status) "
                        + "VALUES (?, ?, ?, JSON_ARRAY(?), 'ON_SALE')",
                999999, "无效外键测试", "/images/products/101-1.png", "/images/products/101-1.png"))
                .isInstanceOf(DataAccessException.class)
                .hasMessageContaining("foreign key constraint fails");
        assertThat(count("SELECT COUNT(*) FROM products")).isEqualTo(productCountBefore);

        assertThatThrownBy(() -> jdbcTemplate.update(
                "INSERT INTO section_products (section_id, product_id, sort_order) VALUES (?, ?, ?)",
                1, 999999, 99))
                .isInstanceOf(DataAccessException.class)
                .hasMessageContaining("foreign key constraint fails");
    }

    @Test
    @Order(5)
    void allDatabaseImagePathsExistInFixtures() throws Exception {
        Path fixturesRoot = Path.of("..", "fixtures").toAbsolutePath().normalize();
        List<ProductImageRecord> products = jdbcTemplate.query(
                "SELECT id, cover_url, images FROM products ORDER BY id",
                (resultSet, rowNum) -> new ProductImageRecord(
                        resultSet.getLong("id"),
                        resultSet.getString("cover_url"),
                        resultSet.getString("images")));
        assertThat(products).hasSize(36);

        Set<String> covers = new HashSet<>();
        for (ProductImageRecord product : products) {
            assertImageExists(fixturesRoot, product.coverUrl());
            covers.add(product.coverUrl());
            JsonNode images = objectMapper.readTree(product.images());
            assertThat(images.isArray()).as("images JSON array for product %d", product.id()).isTrue();
            assertThat(images.size()).isGreaterThanOrEqualTo(1);
            assertThat(images.get(0).asText()).isEqualTo(product.coverUrl());
            for (JsonNode image : images) {
                assertImageExists(fixturesRoot, image.asText());
            }
        }
        assertThat(covers).hasSize(36);

        List<String> categoryIcons = jdbcTemplate.queryForList(
                "SELECT icon_url FROM categories ORDER BY id", String.class);
        assertThat(categoryIcons).hasSize(6);
        for (String icon : categoryIcons) {
            assertImageExists(fixturesRoot, icon);
        }

        List<String> bannerImages = jdbcTemplate.queryForList(
                "SELECT image_url FROM banners ORDER BY id", String.class);
        assertThat(bannerImages).hasSize(3);
        for (String image : bannerImages) {
            assertImageExists(fixturesRoot, image);
        }
    }

    private void importFixture() {
        Path fixturePath = Path.of("..", "fixtures", "catalog.sql").toAbsolutePath().normalize();
        assertThat(Files.isRegularFile(fixturePath)).as("fixture file %s", fixturePath).isTrue();
        ResourceDatabasePopulator populator = new ResourceDatabasePopulator();
        populator.setSqlScriptEncoding("UTF-8");
        populator.addScript(new FileSystemResource(fixturePath.toFile()));
        populator.execute(dataSource);
    }

    private List<String> businessTables() {
        return jdbcTemplate.queryForList(
                "SELECT LOWER(table_name) FROM information_schema.tables "
                        + "WHERE table_schema = DATABASE() AND table_name IN "
                        + "('categories','products','product_skus','banners','sections','section_products',"
                        + "'cart_items','addresses','orders','order_items') ORDER BY table_name",
                String.class);
    }

    private void assertBaselineCounts() {
        assertThat(count("SELECT COUNT(*) FROM categories")).isEqualTo(6);
        assertThat(count("SELECT COUNT(*) FROM products")).isEqualTo(36);
        assertThat(count("SELECT COUNT(*) FROM banners")).isEqualTo(3);
        assertThat(count("SELECT COUNT(*) FROM sections")).isEqualTo(4);
        assertThat(jdbcTemplate.queryForList(
                "SELECT code FROM sections ORDER BY sort_order", String.class))
                .containsExactly("special", "hot", "bundle", "recommend");
        assertThat(count("SELECT COUNT(*) FROM (SELECT category_id FROM products "
                + "GROUP BY category_id HAVING COUNT(*) <> 6) t")).isZero();
        assertThat(count("SELECT COUNT(*) FROM section_products")).isEqualTo(58);
        assertThat(count("SELECT COUNT(*) FROM product_skus")).isEqualTo(64);
    }

    private void assertRecommendContainsAllProducts() {
        assertThat(count("SELECT COUNT(*) FROM section_products sp "
                + "JOIN sections s ON s.id = sp.section_id WHERE s.code = 'recommend'")).isEqualTo(36);
        assertThat(count("SELECT COUNT(DISTINCT sp.product_id) FROM section_products sp "
                + "JOIN sections s ON s.id = sp.section_id WHERE s.code = 'recommend'")).isEqualTo(36);
        assertThat(count("SELECT COUNT(*) FROM products p WHERE NOT EXISTS ("
                + "SELECT 1 FROM section_products sp JOIN sections s ON s.id = sp.section_id "
                + "WHERE s.code = 'recommend' AND sp.product_id = p.id)")).isZero();
    }

    private void assertProduct101Price() {
        assertThat(jdbcTemplate.queryForObject(
                "SELECT name FROM products WHERE id = 101", String.class)).isEqualTo("横线笔记本");
        assertThat(jdbcTemplate.queryForObject(
                "SELECT MIN(price_cent) FROM product_skus WHERE product_id = 101 AND status = 'ON_SALE'",
                Integer.class)).isEqualTo(350);
        assertThat(jdbcTemplate.queryForObject(
                "SELECT MAX(price_cent) FROM product_skus WHERE product_id = 101 AND status = 'ON_SALE'",
                Integer.class)).isGreaterThan(350);
        assertThat(jdbcTemplate.queryForObject(
                "SELECT price_cent FROM product_skus WHERE product_id = 101 AND spec_name = 'A5 单本'",
                Integer.class)).isEqualTo(350);
    }

    private void assertEveryProductHasSku() {
        assertThat(count("SELECT COUNT(*) FROM products p WHERE NOT EXISTS ("
                + "SELECT 1 FROM product_skus s WHERE s.product_id = p.id)")).isZero();
    }

    private int count(String sql) {
        Integer value = jdbcTemplate.queryForObject(sql, Integer.class);
        assertThat(value).isNotNull();
        return value;
    }

    private void assertImageExists(Path fixturesRoot, String imageUrl) {
        assertThat(imageUrl).startsWith("/images/");
        Path imageFile = fixturesRoot.resolve(imageUrl.substring(1)).normalize();
        assertThat(imageFile).startsWith(fixturesRoot);
        assertThat(Files.isRegularFile(imageFile)).as("image file %s", imageUrl).isTrue();
        try {
            assertThat(Files.size(imageFile)).as("image size %s", imageUrl).isPositive();
        } catch (Exception exception) {
            throw new AssertionError("failed to read image " + imageUrl, exception);
        }
    }

    private record ProductImageRecord(long id, String coverUrl, String images) {
    }
}
