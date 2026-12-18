package com.amall.auth.dto;

public record LoginResult(String token, String expiresAt, UserInfo user) {
}
