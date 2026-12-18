package com.amall.catalog.dto;

public record ProductSummary(
        long id,
        String name,
        int minPriceCent,
        String coverUrl,
        boolean inStock) {
}
