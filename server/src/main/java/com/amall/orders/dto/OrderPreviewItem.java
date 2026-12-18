package com.amall.orders.dto;

public record OrderPreviewItem(
        long cartItemId,
        long skuId,
        long productId,
        String productName,
        String coverUrl,
        String specName,
        int unitPriceCent,
        int quantity,
        int subtotalCent) {
}
