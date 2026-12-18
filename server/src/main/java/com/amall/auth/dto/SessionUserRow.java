package com.amall.auth.dto;

import java.time.LocalDateTime;

public record SessionUserRow(
        long sessionId,
        long userId,
        LocalDateTime expiresAt,
        String account,
        String nickname,
        String avatarUrl) {
}
