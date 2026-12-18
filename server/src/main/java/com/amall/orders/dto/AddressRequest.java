package com.amall.orders.dto;

public record AddressRequest(
        String recipient,
        String phone,
        String province,
        String city,
        String district,
        String detailAddress,
        Boolean isDefault) {
}
