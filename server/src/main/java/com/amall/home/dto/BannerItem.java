package com.amall.home.dto;

public record BannerItem(
        long id,
        String imageUrl,
        String targetType,
        long targetId,
        int sortOrder) {
}
