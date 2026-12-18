package com.amall.cart.dto;

import java.util.List;

public record CartView(List<CartItemView> items, int totalQuantity, int totalAmountCent) {
}
