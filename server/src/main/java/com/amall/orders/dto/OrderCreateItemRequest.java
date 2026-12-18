package com.amall.orders.dto;

public record OrderCreateItemRequest(
        Long cartItemId, Long skuId, Integer quantity, Integer unitPriceCent) {
}
