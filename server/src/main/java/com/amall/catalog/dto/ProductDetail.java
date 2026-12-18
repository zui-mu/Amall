package com.amall.catalog.dto;

import java.util.List;

public record ProductDetail(
        long id,
        long categoryId,
        String categoryName,
        String name,
        String description,
        String coverUrl,
        List<String> images,
        int minPriceCent,
        boolean inStock,
        List<ProductSku> skus) {
}
