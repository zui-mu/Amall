package com.amall.cart.dto;

public record CartItemView(
        long id,
        long skuId,
        long productId,
        String productName,
        String specName,
        String coverUrl,
        int priceCent,
        int stock,
        int quantity,
        int subtotalCent,
        boolean available,
        String productStatus,
        String skuStatus) {
}
