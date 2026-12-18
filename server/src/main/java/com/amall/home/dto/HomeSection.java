package com.amall.home.dto;

import com.amall.catalog.dto.ProductSummary;
import java.util.List;

public record HomeSection(
        long id,
        String code,
        String name,
        int sortOrder,
        List<ProductSummary> products) {
}
