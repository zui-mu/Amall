package com.amall.orders.dto;

import java.util.List;

public record OrderCreateRequest(Long addressId, List<OrderCreateItemRequest> items) {
}
