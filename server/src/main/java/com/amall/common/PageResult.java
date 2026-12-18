package com.amall.common;

import java.util.List;

public record PageResult<T>(List<T> items, int page, int size, long total, boolean hasMore) {

    public PageResult {
        items = items == null ? List.of() : List.copyOf(items);
    }
}
