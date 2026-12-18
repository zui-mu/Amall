package com.amall.orders.dto;

import java.util.List;

public record OrderPreviewRequest(Long addressId, List<Long> cartItemIds) {
}
