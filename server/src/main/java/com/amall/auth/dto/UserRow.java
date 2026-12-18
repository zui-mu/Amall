package com.amall.auth.dto;

public record UserRow(long id, String account, String passwordHash, String nickname, String avatarUrl, String status) {
}
