package com.amall.orders.dto;

public record Address(
        long id,
        String recipient,
        String phone,
        String province,
        String city,
        String district,
        String detailAddress,
        boolean isDefault) {
}
