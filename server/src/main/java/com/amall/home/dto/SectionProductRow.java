package com.amall.home.dto;

public record SectionProductRow(
        long sectionId,
        long id,
        String name,
        int minPriceCent,
        String coverUrl,
        boolean inStock) {
}
