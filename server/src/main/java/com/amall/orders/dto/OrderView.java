package com.amall.orders.dto;

import java.util.List;

public record OrderView(
        long id,
        String orderNo,
        String status,
        int goodsAmountCent,
        int shippingFeeCent,
        int payableAmountCent,
        String recipient,
        String phone,
        String province,
        String city,
        String district,
        String detailAddress,
        String createdAt,
        String paidAt,
        String cancelledAt,
        String completedAt,
        List<OrderItemView> items) {
}
