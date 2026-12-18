package com.amall.orders.dto;

public record OrderItemView(
        long id,
        long productId,
        long skuId,
        String productName,
        String coverUrl,
        String specName,
        int unitPriceCent,
        int quantity,
        int subtotalCent) {
}
