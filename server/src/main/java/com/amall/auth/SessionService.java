package com.amall.auth;

import com.amall.auth.dto.AuthPrincipal;
import com.amall.auth.dto.LoginResult;
import com.amall.auth.dto.SessionUserRow;
import com.amall.auth.dto.UserInfo;
import com.amall.auth.dto.UserRow;
import com.amall.common.BusinessException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.Base64;
import java.util.HexFormat;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

@Service
public class SessionService {

    private static final SecureRandom SECURE_RANDOM = new SecureRandom();
    private static final ZoneOffset DB_OFFSET = ZoneOffset.ofHours(8);
    private final AuthMapper authMapper;
    private final PasswordEncoder passwordEncoder;

    public SessionService(AuthMapper authMapper, PasswordEncoder passwordEncoder) {
        this.authMapper = authMapper;
        this.passwordEncoder = passwordEncoder;
    }

    public LoginResult login(String account, String password) {
        String normalizedAccount = account == null ? "" : account.trim();
        UserRow user = normalizedAccount.isEmpty() ? null : authMapper.selectActiveUserByAccount(normalizedAccount);
        if (user == null || password == null || !passwordEncoder.matches(password, user.passwordHash())) {
            throw new BusinessException(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", "账号或密码错误");
        }
        String rawToken = randomToken();
        authMapper.insertSession(user.id(), hashToken(rawToken));
        SessionUserRow session = authMapper.selectActiveSessionByTokenHash(hashToken(rawToken));
        if (session == null) {
            throw new BusinessException(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", "登录状态创建失败");
        }
        String expiresAt = OffsetDateTime.of(session.expiresAt(), DB_OFFSET)
                .format(DateTimeFormatter.ISO_OFFSET_DATE_TIME);
        return new LoginResult(
                rawToken,
                expiresAt,
                new UserInfo(user.id(), user.account(), user.nickname(), nullToEmpty(user.avatarUrl())));
    }

    public AuthPrincipal authenticate(String rawToken) {
        if (rawToken == null || rawToken.isBlank()) {
            return null;
        }
        SessionUserRow row = authMapper.selectActiveSessionByTokenHash(hashToken(rawToken.trim()));
        if (row == null) {
            return null;
        }
        return new AuthPrincipal(
                row.sessionId(),
                new UserInfo(row.userId(), row.account(), row.nickname(), nullToEmpty(row.avatarUrl())));
    }

    public void logout(long sessionId) {
        authMapper.revokeSession(sessionId);
    }

    public static String randomToken() {
        byte[] bytes = new byte[32];
        SECURE_RANDOM.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    public static String hashToken(String rawToken) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            return HexFormat.of().formatHex(digest.digest(rawToken.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 unavailable", exception);
        }
    }

    private static String nullToEmpty(String value) {
        return value == null ? "" : value;
    }
}
