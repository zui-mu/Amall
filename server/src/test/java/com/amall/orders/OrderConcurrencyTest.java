package com.amall.orders;

import static org.assertj.core.api.Assertions.assertThat;

import com.amall.common.BusinessException;
import com.amall.orders.dto.OrderCreateItemRequest;
import com.amall.orders.dto.OrderCreateRequest;
import com.amall.orders.dto.OrderRow;
import com.amall.orders.dto.OrderView;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.Callable;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class OrderConcurrencyTest extends OrderTestSupport {

    @Autowired
    private OrderService orderService;

    private long userA;
    private long userB;
    private long addressA;
    private long addressB;

    @BeforeEach
    void setUp() throws Exception {
        prepareBase();
        userA = userId(USER_A);
        userB = userId(USER_B);
        addressA = addAddress(tokenA, "并发用户A", "13800000031", "并发路 A");
        addressB = addAddress(tokenB, "并发用户B", "13800000032", "并发路 B");
    }

    @AfterEach
    void tearDown() {
        jdbcTemplate.update("DELETE FROM orders WHERE user_id IN (?, ?)", userA, userB);
        jdbcTemplate.update("DELETE FROM cart_items WHERE user_id IN (?, ?)", userA, userB);
        cleanupAll();
    }

    @Test
    void sameKeyConcurrentSubmissionsCreateSingleOrderAcrossThreeRounds() throws Exception {
        for (int round = 1; round <= 3; round++) {
            long productId = createProductWithSku("并发同键商品" + round, "标准", 350, 10);
            long sku = skuId(productId, "标准");
            addCart(tokenA, sku, 2);
            long cartId = cartItemIdForSku(tokenA, sku);
            String key = "concurrent-same-key-" + round;
            OrderCreateRequest request = new OrderCreateRequest(
                    addressA, List.of(new OrderCreateItemRequest(cartId, sku, 2, 350)));

            List<Object> results = runConcurrently(
                    () -> createSafely(userA, key, request),
                    () -> createSafely(userA, key, request));

            assertThat(results).allMatch(result -> result instanceof OrderView);
            OrderView first = (OrderView) results.get(0);
            OrderView second = (OrderView) results.get(1);
            assertThat(first.id()).isEqualTo(second.id());
            assertThat(first.orderNo()).isEqualTo(second.orderNo());
            assertThat(jdbcTemplate.queryForObject(
                            "SELECT COUNT(*) FROM orders WHERE user_id = ? AND request_key = ?",
                            Integer.class, userA, key))
                    .isEqualTo(1);
            assertThat(jdbcTemplate.queryForObject(
                            "SELECT COUNT(*) FROM order_items WHERE order_id = ?", Integer.class, first.id()))
                    .isEqualTo(1);
            assertThat(skuStock(sku)).isEqualTo(8);
            assertThat(jdbcTemplate.queryForObject(
                            "SELECT COUNT(*) FROM cart_items WHERE id = ?", Integer.class, cartId))
                    .isZero();
        }
    }

    @Test
    void twoUsersBuyingLastItemOnlyOneSucceedsAcrossThreeRounds() throws Exception {
        for (int round = 1; round <= 3; round++) {
            long productId = createProductWithSku("并发抢购商品" + round, "标准", 450, 1);
            long sku = skuId(productId, "标准");
            addCart(tokenA, sku, 1);
            addCart(tokenB, sku, 1);
            long cartA = cartItemIdForSku(tokenA, sku);
            long cartB = cartItemIdForSku(tokenB, sku);
            String keyA = "last-item-a-" + round;
            String keyB = "last-item-b-" + round;
            OrderCreateRequest requestA = new OrderCreateRequest(
                    addressA, List.of(new OrderCreateItemRequest(cartA, sku, 1, 450)));
            OrderCreateRequest requestB = new OrderCreateRequest(
                    addressB, List.of(new OrderCreateItemRequest(cartB, sku, 1, 450)));

            List<Object> results = runConcurrently(
                    () -> createSafely(userA, keyA, requestA),
                    () -> createSafely(userB, keyB, requestB));

            long successes = results.stream().filter(result -> result instanceof OrderView).count();
            long outOfStock = results.stream().filter("OUT_OF_STOCK"::equals).count();
            assertThat(successes).isEqualTo(1);
            assertThat(outOfStock).isEqualTo(1);
            assertThat(skuStock(sku)).isZero();
            assertThat(jdbcTemplate.queryForObject(
                            "SELECT COUNT(*) FROM orders WHERE request_key IN (?, ?)",
                            Integer.class, keyA, keyB))
                    .isEqualTo(1);
            boolean aWon = results.get(0) instanceof OrderView;
            assertThat(jdbcTemplate.queryForObject(
                            "SELECT COUNT(*) FROM cart_items WHERE id = ?",
                            Integer.class, aWon ? cartA : cartB))
                    .isZero();
            assertThat(jdbcTemplate.queryForObject(
                            "SELECT COUNT(*) FROM cart_items WHERE id = ?",
                            Integer.class, aWon ? cartB : cartA))
                    .isEqualTo(1);
        }
    }

    @Test
    void multiItemOrderSecondSkuInsufficientRollsBackCompletely() throws Exception {
        long p1 = createProductWithSku("回滚商品一", "标准", 350, 5);
        long p2 = createProductWithSku("回滚商品二", "标准", 450, 5);
        long sku1 = skuId(p1, "标准");
        long sku2 = skuId(p2, "标准");
        addCart(tokenA, sku1, 2);
        addCart(tokenA, sku2, 2);
        long cart1 = cartItemIdForSku(tokenA, sku1);
        long cart2 = cartItemIdForSku(tokenA, sku2);
        jdbcTemplate.update("UPDATE product_skus SET stock = 1 WHERE id = ?", sku2);
        String key = "multi-rollback-concurrent";
        OrderCreateRequest request = new OrderCreateRequest(
                addressA,
                List.of(
                        new OrderCreateItemRequest(cart1, sku1, 2, 350),
                        new OrderCreateItemRequest(cart2, sku2, 2, 450)));

        Object result = createSafely(userA, key, request);
        assertThat(result).isEqualTo("OUT_OF_STOCK");
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT COUNT(*) FROM orders WHERE request_key = ?", Integer.class, key))
                .isZero();
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT COUNT(*) FROM order_items WHERE sku_id IN (?, ?)", Integer.class, sku1, sku2))
                .isZero();
        assertThat(skuStock(sku1)).isEqualTo(5);
        assertThat(skuStock(sku2)).isEqualTo(1);
        assertThat(jdbcTemplate.queryForObject(
                        "SELECT COUNT(*) FROM cart_items WHERE id IN (?, ?)", Integer.class, cart1, cart2))
                .isEqualTo(2);
    }

    @Test
    void payCancelRaceAndDuplicateCancelOnlyRestoreStockOnceAcrossThreeRounds() throws Exception {
        for (int round = 1; round <= 3; round++) {
            long p1 = createProductWithSku("付款取消竞争商品" + round, "标准", 350, 5);
            long sku1 = skuId(p1, "标准");
            addCart(tokenA, sku1, 1);
            long cart1 = cartItemIdForSku(tokenA, sku1);
            OrderView created = orderService.createOrder(
                    userA,
                    "pay-cancel-" + round,
                    new OrderCreateRequest(
                            addressA, List.of(new OrderCreateItemRequest(cart1, sku1, 1, 350))));
            assertThat(skuStock(sku1)).isEqualTo(4);

            List<Object> results = runConcurrently(
                    () -> paySafely(userA, created.id()),
                    () -> cancelSafely(userA, created.id()));
            long successes = results.stream().filter(result -> result instanceof OrderView).count();
            long invalid = results.stream().filter("INVALID_ORDER_STATE"::equals).count();
            assertThat(successes).isEqualTo(1);
            assertThat(invalid).isEqualTo(1);
            OrderRow finalOrder = jdbcTemplate.queryForObject(
                    "SELECT status FROM orders WHERE id = ?", (rs, rowNum) -> {
                        OrderRow row = new OrderRow();
                        row.setStatus(rs.getString("status"));
                        return row;
                    }, created.id());
            if (OrderStatus.PENDING_RECEIPT.equals(finalOrder.getStatus())) {
                assertThat(skuStock(sku1)).isEqualTo(4);
            } else {
                assertThat(finalOrder.getStatus()).isEqualTo(OrderStatus.CANCELLED);
                assertThat(skuStock(sku1)).isEqualTo(5);
            }

            long p2 = createProductWithSku("重复取消商品" + round, "标准", 450, 5);
            long sku2 = skuId(p2, "标准");
            addCart(tokenA, sku2, 2);
            long cart2 = cartItemIdForSku(tokenA, sku2);
            OrderView cancelOrder = orderService.createOrder(
                    userA,
                    "dup-cancel-" + round,
                    new OrderCreateRequest(
                            addressA, List.of(new OrderCreateItemRequest(cart2, sku2, 2, 450))));
            assertThat(skuStock(sku2)).isEqualTo(3);
            List<Object> cancelResults = runConcurrently(
                    () -> cancelSafely(userA, cancelOrder.id()),
                    () -> cancelSafely(userA, cancelOrder.id()));
            assertThat(cancelResults.stream().filter(result -> result instanceof OrderView).count())
                    .isEqualTo(1);
            assertThat(cancelResults.stream().filter("INVALID_ORDER_STATE"::equals).count())
                    .isEqualTo(1);
            assertThat(skuStock(sku2)).isEqualTo(5);
            assertThat(jdbcTemplate.queryForObject(
                            "SELECT status FROM orders WHERE id = ?", String.class, cancelOrder.id()))
                    .isEqualTo(OrderStatus.CANCELLED);
            assertThat(jdbcTemplate.queryForObject(
                            "SELECT COUNT(*) FROM orders WHERE user_id = ? AND request_key = ?",
                            Integer.class, userA, "pay-cancel-" + round))
                    .isEqualTo(1);
            assertThat(jdbcTemplate.queryForObject(
                            "SELECT COUNT(*) FROM orders WHERE user_id = ? AND request_key = ?",
                            Integer.class, userA, "dup-cancel-" + round))
                    .isEqualTo(1);
        }
    }

    private Object createSafely(long userId, String key, OrderCreateRequest request) {
        try {
            return orderService.createOrder(userId, key, request);
        } catch (BusinessException error) {
            return error.getCode();
        } catch (Throwable error) {
            return "UNEXPECTED:" + error.getClass().getSimpleName() + ":" + error.getMessage();
        }
    }

    private Object paySafely(long userId, long orderId) {
        try {
            return orderService.mockPay(userId, orderId);
        } catch (BusinessException error) {
            return error.getCode();
        } catch (Throwable error) {
            return "UNEXPECTED:" + error.getClass().getSimpleName() + ":" + error.getMessage();
        }
    }

    private Object cancelSafely(long userId, long orderId) {
        try {
            return orderService.cancelOrder(userId, orderId);
        } catch (BusinessException error) {
            return error.getCode();
        } catch (Throwable error) {
            return "UNEXPECTED:" + error.getClass().getSimpleName() + ":" + error.getMessage();
        }
    }

    private List<Object> runConcurrently(Callable<Object> first, Callable<Object> second)
            throws Exception {
        ExecutorService pool = Executors.newFixedThreadPool(2);
        CountDownLatch ready = new CountDownLatch(2);
        CountDownLatch start = new CountDownLatch(1);
        try {
            Future<Object> f1 = pool.submit(() -> {
                ready.countDown();
                start.await(5, TimeUnit.SECONDS);
                return first.call();
            });
            Future<Object> f2 = pool.submit(() -> {
                ready.countDown();
                start.await(5, TimeUnit.SECONDS);
                return second.call();
            });
            assertThat(ready.await(5, TimeUnit.SECONDS)).isTrue();
            start.countDown();
            List<Object> results = new ArrayList<>();
            results.add(f1.get(15, TimeUnit.SECONDS));
            results.add(f2.get(15, TimeUnit.SECONDS));
            return results;
        } finally {
            pool.shutdownNow();
            pool.awaitTermination(5, TimeUnit.SECONDS);
        }
    }
}
