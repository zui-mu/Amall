package com.amall.orders;

import com.amall.common.BusinessException;
import com.amall.common.PageResult;
import com.amall.common.ValidationException;
import com.amall.orders.dto.Address;
import com.amall.orders.dto.OrderCartRow;
import com.amall.orders.dto.OrderCreateItemRequest;
import com.amall.orders.dto.OrderCreateRequest;
import com.amall.orders.dto.OrderItemRow;
import com.amall.orders.dto.OrderItemView;
import com.amall.orders.dto.OrderPreview;
import com.amall.orders.dto.OrderPreviewItem;
import com.amall.orders.dto.OrderPreviewRequest;
import com.amall.orders.dto.OrderRow;
import com.amall.orders.dto.OrderSkuRow;
import com.amall.orders.dto.OrderView;
import com.amall.orders.dto.AddressRow;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;
import java.util.Set;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionTemplate;

@Service
public class OrderService {

    private static final int SHIPPING_FEE_CENT = 0;
    private static final SecureRandom SECURE_RANDOM = new SecureRandom();
    private static final ZoneOffset DB_OFFSET = ZoneOffset.ofHours(8);
    private static final DateTimeFormatter ORDER_TIME_FORMAT =
            DateTimeFormatter.ofPattern("yyyyMMddHHmmss").withZone(ZoneId.of("Asia/Shanghai"));

    private final OrderMapper orderMapper;
    private final AddressMapper addressMapper;
    private final TransactionTemplate transactionTemplate;

    public OrderService(
            OrderMapper orderMapper,
            AddressMapper addressMapper,
            PlatformTransactionManager transactionManager) {
        this.orderMapper = orderMapper;
        this.addressMapper = addressMapper;
        this.transactionTemplate = new TransactionTemplate(transactionManager);
        this.transactionTemplate.setIsolationLevel(TransactionDefinition.ISOLATION_READ_COMMITTED);
    }

    public OrderPreview preview(long userId, OrderPreviewRequest request) {
        if (request == null) {
            throw new ValidationException("请求体不能为空");
        }
        long addressId = requirePositive(request.addressId(), "addressId");
        List<Long> cartItemIds = normalizeCartItemIds(request.cartItemIds());
        AddressRow address = addressMapper.selectByIdAndUser(addressId, userId);
        if (address == null) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "地址不存在");
        }
        List<OrderCartRow> rows = orderMapper.selectCartRows(userId, cartItemIds);
        if (rows.size() != cartItemIds.size()) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "购物车商品不存在");
        }
        List<OrderPreviewItem> items = new ArrayList<>();
        int goodsAmountCent = 0;
        for (OrderCartRow row : rows) {
            requireSellable(row);
            if (row.getQuantity() < 1 || row.getQuantity() > row.getStock()) {
                throw new BusinessException(HttpStatus.CONFLICT, "OUT_OF_STOCK", "商品库存不足");
            }
            int subtotalCent = row.getPriceCent() * row.getQuantity();
            goodsAmountCent += subtotalCent;
            items.add(new OrderPreviewItem(
                    row.getId(),
                    row.getSkuId(),
                    row.getProductId(),
                    row.getProductName(),
                    nullToEmpty(row.getCoverUrl()),
                    row.getSpecName(),
                    row.getPriceCent(),
                    row.getQuantity(),
                    subtotalCent));
        }
        return new OrderPreview(
                toAddressView(address),
                List.copyOf(items),
                goodsAmountCent,
                SHIPPING_FEE_CENT,
                goodsAmountCent + SHIPPING_FEE_CENT);
    }

    public OrderView createOrder(long userId, String idempotencyKey, OrderCreateRequest request) {
        String key = normalizeRequestKey(idempotencyKey);
        NormalizedOrderRequest normalized = normalizeCreateRequest(request);
        String requestHash = requestHash(normalized);
        try {
            return transactionTemplate.execute(status -> doCreateOrder(userId, key, requestHash, normalized));
        } catch (DuplicateKeyException duplicateKey) {
            OrderView existing = transactionTemplate.execute(status -> {
                OrderRow row = orderMapper.selectOrderByUserAndKey(userId, key);
                return row == null ? null : replay(row, requestHash);
            });
            if (existing != null) {
                return existing;
            }
            throw duplicateKey;
        }
    }

    private OrderView doCreateOrder(
            long userId, String requestKey, String requestHash, NormalizedOrderRequest request) {
        OrderRow existing = orderMapper.selectOrderByUserAndKeyForUpdate(userId, requestKey);
        if (existing != null) {
            return replay(existing, requestHash);
        }
        List<Long> cartItemIds = request.items().stream()
                .map(OrderCreateItemRequest::cartItemId)
                .toList();
        List<OrderCartRow> cartRows = orderMapper.selectCartRowsForUpdate(userId, cartItemIds);
        if (cartRows.size() != cartItemIds.size()) {
            OrderRow raced = orderMapper.selectOrderByUserAndKeyForUpdate(userId, requestKey);
            if (raced != null) {
                return replay(raced, requestHash);
            }
            throw new BusinessException(
                    HttpStatus.CONFLICT, "CART_CHANGED", "购物车商品已变化，请重新确认");
        }
        Map<Long, OrderCartRow> cartById = new HashMap<>();
        for (OrderCartRow row : cartRows) {
            cartById.put(row.getId(), row);
        }
        for (OrderCreateItemRequest item : request.items()) {
            OrderCartRow row = cartById.get(item.cartItemId());
            if (row == null || row.getSkuId() != item.skuId() || row.getQuantity() != item.quantity()) {
                throw new BusinessException(
                        HttpStatus.CONFLICT, "CART_CHANGED", "购物车商品已变化，请重新确认");
            }
        }
        AddressRow address = addressMapper.selectByIdAndUser(request.addressId(), userId);
        if (address == null) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "地址不存在");
        }

        List<ResolvedLine> lines = new ArrayList<>();
        int goodsAmountCent = 0;
        for (OrderCreateItemRequest item : request.items()) {
            OrderSkuRow sku = orderMapper.selectSkuForUpdate(item.skuId());
            if (sku == null) {
                throw new BusinessException(HttpStatus.CONFLICT, "SKU_UNAVAILABLE", "商品已下架或暂不可售");
            }
            requireSellable(sku);
            if (sku.getPriceCent() != item.unitPriceCent()) {
                throw new BusinessException(
                        HttpStatus.CONFLICT, "PRICE_CHANGED", "商品价格已变化，请重新确认");
            }
            if (item.quantity() > sku.getStock()) {
                throw new BusinessException(HttpStatus.CONFLICT, "OUT_OF_STOCK", "商品库存不足");
            }
            int subtotalCent = sku.getPriceCent() * item.quantity();
            goodsAmountCent += subtotalCent;
            lines.add(new ResolvedLine(item, sku, subtotalCent));
        }
        int payableAmountCent = goodsAmountCent + SHIPPING_FEE_CENT;

        for (ResolvedLine line : lines) {
            int updated = orderMapper.deductStock(line.item().skuId(), line.item().quantity());
            if (updated != 1) {
                throw new BusinessException(HttpStatus.CONFLICT, "OUT_OF_STOCK", "商品库存不足");
            }
        }

        OrderRow order = new OrderRow();
        order.setOrderNo(generateOrderNo());
        order.setUserId(userId);
        order.setStatus(OrderStatus.PENDING_PAYMENT);
        order.setGoodsAmountCent(goodsAmountCent);
        order.setShippingFeeCent(SHIPPING_FEE_CENT);
        order.setPayableAmountCent(payableAmountCent);
        order.setRecipient(address.getRecipient());
        order.setPhone(address.getPhone());
        order.setProvince(address.getProvince());
        order.setCity(address.getCity());
        order.setDistrict(address.getDistrict());
        order.setDetailAddress(address.getDetailAddress());
        order.setRequestKey(requestKey);
        order.setRequestHash(requestHash);
        order.setCreatedAt(LocalDateTime.now(DB_OFFSET));
        orderMapper.insertOrder(order);

        for (ResolvedLine line : lines) {
            OrderItemRow itemRow = new OrderItemRow();
            itemRow.setOrderId(order.getId());
            itemRow.setProductId(line.sku().getProductId());
            itemRow.setSkuId(line.sku().getSkuId());
            itemRow.setProductName(line.sku().getProductName());
            itemRow.setCoverUrl(nullToEmpty(line.sku().getCoverUrl()));
            itemRow.setSpecName(line.sku().getSpecName());
            itemRow.setUnitPriceCent(line.sku().getPriceCent());
            itemRow.setQuantity(line.item().quantity());
            itemRow.setSubtotalCent(line.subtotalCent());
            orderMapper.insertOrderItem(itemRow);
        }

        int deleted = orderMapper.deleteCartItems(userId, cartItemIds);
        if (deleted != cartItemIds.size()) {
            throw new BusinessException(
                    HttpStatus.CONFLICT, "CART_CHANGED", "购物车商品已变化，请重新确认");
        }
        OrderRow saved = orderMapper.selectOrderByIdAndUser(order.getId(), userId);
        return buildView(saved, orderMapper.selectOrderItems(saved.getId()));
    }

    private OrderView replay(OrderRow existing, String requestHash) {
        if (!existing.getRequestHash().equals(requestHash)) {
            throw new BusinessException(
                    HttpStatus.CONFLICT,
                    "IDEMPOTENCY_CONFLICT",
                    "请求标识已用于不同的下单内容");
        }
        return buildView(existing, orderMapper.selectOrderItems(existing.getId()));
    }

    public PageResult<OrderView> listOrders(
            long userId, String status, Integer pageValue, Integer sizeValue) {
        String normalizedStatus = normalizeStatus(status);
        int page = pageValue == null ? 1 : pageValue;
        int size = sizeValue == null ? 10 : sizeValue;
        if (page < 1) {
            throw new ValidationException("page: 必须大于等于 1");
        }
        if (size < 1 || size > 50) {
            throw new ValidationException("size: 必须在 1 到 50 之间");
        }
        long total = orderMapper.countOrders(userId, normalizedStatus);
        long offset = (long) (page - 1) * size;
        List<OrderView> items = new ArrayList<>();
        if (total > 0 && offset < total) {
            for (OrderRow row : orderMapper.selectOrders(userId, normalizedStatus, size, offset)) {
                items.add(buildView(row, orderMapper.selectOrderItems(row.getId())));
            }
        }
        boolean hasMore = (long) page * size < total;
        return new PageResult<>(List.copyOf(items), page, size, total, hasMore);
    }

    public OrderView getOrder(long userId, long orderId) {
        requirePositive(orderId, "id");
        OrderRow row = orderMapper.selectOrderByIdAndUser(orderId, userId);
        if (row == null) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "订单不存在");
        }
        return buildView(row, orderMapper.selectOrderItems(orderId));
    }

    public OrderView mockPay(long userId, long orderId) {
        return transactionTemplate.execute(status -> {
            OrderRow order = lockOwnedOrder(userId, orderId);
            if (!OrderStatus.PENDING_PAYMENT.equals(order.getStatus())) {
                throw new BusinessException(
                        HttpStatus.CONFLICT, "INVALID_ORDER_STATE", "订单当前状态不可付款");
            }
            int updated = orderMapper.markPaid(orderId, userId, LocalDateTime.now(DB_OFFSET));
            if (updated != 1) {
                throw new BusinessException(
                        HttpStatus.CONFLICT, "INVALID_ORDER_STATE", "订单当前状态不可付款");
            }
            return buildView(orderMapper.selectOrderByIdAndUser(orderId, userId),
                    orderMapper.selectOrderItems(orderId));
        });
    }

    public OrderView cancelOrder(long userId, long orderId) {
        return transactionTemplate.execute(status -> {
            OrderRow order = lockOwnedOrder(userId, orderId);
            if (!OrderStatus.PENDING_PAYMENT.equals(order.getStatus())) {
                throw new BusinessException(
                        HttpStatus.CONFLICT, "INVALID_ORDER_STATE", "订单当前状态不可取消");
            }
            int updated = orderMapper.markCancelled(orderId, userId, LocalDateTime.now(DB_OFFSET));
            if (updated != 1) {
                throw new BusinessException(
                        HttpStatus.CONFLICT, "INVALID_ORDER_STATE", "订单当前状态不可取消");
            }
            for (OrderItemRow item : orderMapper.selectOrderItems(orderId)) {
                orderMapper.restoreStock(item.getSkuId(), item.getQuantity());
            }
            return buildView(orderMapper.selectOrderByIdAndUser(orderId, userId),
                    orderMapper.selectOrderItems(orderId));
        });
    }

    public OrderView confirmReceipt(long userId, long orderId) {
        return transactionTemplate.execute(status -> {
            OrderRow order = lockOwnedOrder(userId, orderId);
            if (!OrderStatus.PENDING_RECEIPT.equals(order.getStatus())) {
                throw new BusinessException(
                        HttpStatus.CONFLICT, "INVALID_ORDER_STATE", "订单当前状态不可确认收货");
            }
            int updated = orderMapper.markCompleted(orderId, userId, LocalDateTime.now(DB_OFFSET));
            if (updated != 1) {
                throw new BusinessException(
                        HttpStatus.CONFLICT, "INVALID_ORDER_STATE", "订单当前状态不可确认收货");
            }
            return buildView(orderMapper.selectOrderByIdAndUser(orderId, userId),
                    orderMapper.selectOrderItems(orderId));
        });
    }

    private OrderRow lockOwnedOrder(long userId, long orderId) {
        requirePositive(orderId, "id");
        OrderRow order = orderMapper.selectOrderByIdAndUserForUpdate(orderId, userId);
        if (order == null) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "订单不存在");
        }
        return order;
    }

    private static void requireSellable(OrderCartRow row) {
        boolean onSale = "ON_SALE".equals(row.getProductStatus())
                && "ON_SALE".equals(row.getSkuStatus())
                && row.isCategoryEnabled();
        if (!onSale) {
            throw new BusinessException(HttpStatus.CONFLICT, "SKU_UNAVAILABLE", "商品已下架或暂不可售");
        }
    }

    private static void requireSellable(OrderSkuRow sku) {
        boolean onSale = "ON_SALE".equals(sku.getProductStatus())
                && "ON_SALE".equals(sku.getSkuStatus())
                && sku.isCategoryEnabled();
        if (!onSale) {
            throw new BusinessException(HttpStatus.CONFLICT, "SKU_UNAVAILABLE", "商品已下架或暂不可售");
        }
    }

    private static List<Long> normalizeCartItemIds(List<Long> ids) {
        if (ids == null || ids.isEmpty()) {
            throw new ValidationException("cartItemIds: 请选择要结算的商品");
        }
        Set<Long> seen = new HashSet<>();
        List<Long> normalized = new ArrayList<>();
        for (Long id : ids) {
            if (id == null || id <= 0) {
                throw new ValidationException("cartItemIds: 条目 ID 必须大于 0");
            }
            if (!seen.add(id)) {
                throw new ValidationException("cartItemIds: 不能包含重复条目");
            }
            normalized.add(id);
        }
        return normalized;
    }

    private static NormalizedOrderRequest normalizeCreateRequest(OrderCreateRequest request) {
        if (request == null) {
            throw new ValidationException("请求体不能为空");
        }
        long addressId = requirePositive(request.addressId(), "addressId");
        if (request.items() == null || request.items().isEmpty()) {
            throw new ValidationException("items: 请选择要结算的商品");
        }
        Set<Long> cartIds = new HashSet<>();
        Set<Long> skuIds = new HashSet<>();
        List<OrderCreateItemRequest> items = new ArrayList<>();
        for (OrderCreateItemRequest item : request.items()) {
            if (item == null) {
                throw new ValidationException("items: 条目不能为空");
            }
            long cartItemId = requirePositive(item.cartItemId(), "items.cartItemId");
            long skuId = requirePositive(item.skuId(), "items.skuId");
            if (item.quantity() == null || item.quantity() < 1) {
                throw new ValidationException("items.quantity: 必须大于等于 1");
            }
            if (item.unitPriceCent() == null || item.unitPriceCent() < 0) {
                throw new ValidationException("items.unitPriceCent: 必须大于等于 0");
            }
            if (!cartIds.add(cartItemId)) {
                throw new ValidationException("items: 不能包含重复购物车条目");
            }
            if (!skuIds.add(skuId)) {
                throw new ValidationException("items: 不能包含重复 SKU");
            }
            items.add(new OrderCreateItemRequest(cartItemId, skuId, item.quantity(), item.unitPriceCent()));
        }
        items.sort(Comparator.comparingLong(OrderCreateItemRequest::skuId)
                .thenComparingLong(OrderCreateItemRequest::cartItemId));
        return new NormalizedOrderRequest(addressId, List.copyOf(items));
    }

    private static String normalizeRequestKey(String rawKey) {
        String key = rawKey == null ? "" : rawKey.trim();
        if (key.isEmpty()) {
            throw new ValidationException("Idempotency-Key: 不能为空");
        }
        if (key.length() > 128) {
            throw new ValidationException("Idempotency-Key: 长度不能超过 128");
        }
        return key;
    }

    private static String requestHash(NormalizedOrderRequest request) {
        StringBuilder canonical = new StringBuilder();
        canonical.append("addressId=").append(request.addressId()).append(";items=");
        boolean first = true;
        for (OrderCreateItemRequest item : request.items()) {
            if (!first) {
                canonical.append('|');
            }
            first = false;
            canonical.append(item.cartItemId())
                    .append(':').append(item.skuId())
                    .append(':').append(item.quantity())
                    .append(':').append(item.unitPriceCent());
        }
        return sha256(canonical.toString());
    }

    private static String sha256(String text) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            return HexFormat.of().formatHex(digest.digest(text.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 unavailable", exception);
        }
    }

    private static String generateOrderNo() {
        StringBuilder builder = new StringBuilder("AM")
                .append(ORDER_TIME_FORMAT.format(Instant.now()));
        for (int i = 0; i < 10; i++) {
            builder.append(SECURE_RANDOM.nextInt(10));
        }
        return builder.toString();
    }

    private static String normalizeStatus(String status) {
        if (status == null) {
            return null;
        }
        String trimmed = status.trim();
        if (trimmed.isEmpty()) {
            return null;
        }
        if (!OrderStatus.isValid(trimmed)) {
            throw new ValidationException(
                    "status: 仅支持 PENDING_PAYMENT、PENDING_RECEIPT、COMPLETED、CANCELLED");
        }
        return trimmed;
    }

    private static long requirePositive(Long value, String field) {
        if (value == null || value <= 0) {
            throw new ValidationException(field + ": 必须大于 0 的整数");
        }
        return value;
    }

    private static Address toAddressView(AddressRow row) {
        return new Address(
                row.getId(),
                row.getRecipient(),
                row.getPhone(),
                row.getProvince(),
                row.getCity(),
                row.getDistrict(),
                row.getDetailAddress(),
                row.getIsDefault());
    }

    private static OrderView buildView(OrderRow row, List<OrderItemRow> itemRows) {
        List<OrderItemView> items = new ArrayList<>();
        for (OrderItemRow item : itemRows) {
            items.add(new OrderItemView(
                    item.getId(),
                    item.getProductId(),
                    item.getSkuId(),
                    item.getProductName(),
                    nullToEmpty(item.getCoverUrl()),
                    item.getSpecName(),
                    item.getUnitPriceCent(),
                    item.getQuantity(),
                    item.getSubtotalCent()));
        }
        return new OrderView(
                row.getId(),
                row.getOrderNo(),
                row.getStatus(),
                row.getGoodsAmountCent(),
                row.getShippingFeeCent(),
                row.getPayableAmountCent(),
                row.getRecipient(),
                row.getPhone(),
                row.getProvince(),
                row.getCity(),
                row.getDistrict(),
                row.getDetailAddress(),
                formatTime(row.getCreatedAt()),
                formatTime(row.getPaidAt()),
                formatTime(row.getCancelledAt()),
                formatTime(row.getCompletedAt()),
                List.copyOf(items));
    }

    private static String formatTime(LocalDateTime value) {
        if (value == null) {
            return null;
        }
        return OffsetDateTime.of(value, DB_OFFSET).format(DateTimeFormatter.ISO_OFFSET_DATE_TIME);
    }

    private static String nullToEmpty(String value) {
        return value == null ? "" : value;
    }

    private record NormalizedOrderRequest(long addressId, List<OrderCreateItemRequest> items) {
    }

    private record ResolvedLine(OrderCreateItemRequest item, OrderSkuRow sku, int subtotalCent) {
    }
}
