package com.amall.home.dto;

public record CategoryItem(
        long id,
        String name,
        String iconUrl,
        int sortOrder) {
}
