package com.amall.orders.dto;

import java.util.List;

public record OrderPreview(
        Address address,
        List<OrderPreviewItem> items,
        int goodsAmountCent,
        int shippingFeeCent,
        int payableAmountCent) {
}
