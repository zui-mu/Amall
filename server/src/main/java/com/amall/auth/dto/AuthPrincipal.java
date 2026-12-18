package com.amall.auth.dto;

public record AuthPrincipal(long sessionId, UserInfo user) {
}
