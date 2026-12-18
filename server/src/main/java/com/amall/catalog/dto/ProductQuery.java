package com.amall.catalog.dto;

import com.amall.common.ValidationException;

public record ProductQuery(
        String query,
        Long categoryId,
        String section,
        int page,
        int size,
        String sort,
        Integer minPriceCent,
        Integer maxPriceCent) {

    public static final int DEFAULT_PAGE = 1;
    public static final int DEFAULT_SIZE = 10;
    public static final int MAX_SIZE = 50;
    public static final String SORT_PRICE_ASC = "price_asc";
    public static final String SORT_PRICE_DESC = "price_desc";

    public ProductQuery {
        if (page < DEFAULT_PAGE) {
            throw new ValidationException("page: 必须大于等于 1");
        }
        if (size < 1 || size > MAX_SIZE) {
            throw new ValidationException("size: 必须在 1 到 50 之间");
        }
        if (categoryId != null && categoryId <= 0) {
            throw new ValidationException("categoryId: 必须大于 0 的整数");
        }
        query = normalize(query);
        section = normalize(section);
        sort = normalizeSort(sort);
        if (minPriceCent != null && minPriceCent < 0) {
            throw new ValidationException("minPriceCent: 必须大于等于 0 的整数");
        }
        if (maxPriceCent != null && maxPriceCent < 0) {
            throw new ValidationException("maxPriceCent: 必须大于等于 0 的整数");
        }
        if (minPriceCent != null && maxPriceCent != null && minPriceCent > maxPriceCent) {
            throw new ValidationException("minPriceCent: 不能大于 maxPriceCent");
        }
    }

    public ProductQuery(String query, Long categoryId, String section, int page, int size) {
        this(query, categoryId, section, page, size, null, null, null);
    }

    private static String normalize(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }

    private static String normalizeSort(String value) {
        String normalized = normalize(value);
        if (normalized == null) {
            return null;
        }
        String lower = normalized.toLowerCase();
        if (SORT_PRICE_ASC.equals(lower) || SORT_PRICE_DESC.equals(lower)) {
            return lower;
        }
        throw new ValidationException("sort: 仅支持 price_asc 或 price_desc");
    }
}
