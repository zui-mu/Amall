package com.amall.auth;

import com.amall.auth.dto.AuthPrincipal;
import com.amall.common.ApiResponse;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import org.springframework.http.HttpStatus;
import org.springframework.web.filter.OncePerRequestFilter;

public class SessionAuthFilter extends OncePerRequestFilter {

    public static final String PRINCIPAL_ATTRIBUTE = "amall.auth.principal";
    public static final String SESSION_COOKIE = "AMALL_SESSION";
    public static final String CSRF_COOKIE = "AMALL_CSRF";
    public static final String CSRF_HEADER = "X-CSRF-TOKEN";
    public static final String CLIENT_PLATFORM_HEADER = "X-Client-Platform";

    private final SessionService sessionService;
    private final ObjectMapper objectMapper;

    public SessionAuthFilter(SessionService sessionService, ObjectMapper objectMapper) {
        this.sessionService = sessionService;
        this.objectMapper = objectMapper;
    }

    @Override
    protected void doFilterInternal(
            HttpServletRequest request, HttpServletResponse response, FilterChain filterChain)
            throws ServletException, IOException {
        String path = request.getRequestURI();
        String authorization = request.getHeader("Authorization");
        String rawToken = null;
        String channel = null;
        if (authorization != null && !authorization.isBlank()) {
            if (authorization.regionMatches(true, 0, "Bearer ", 0, 7)) {
                rawToken = authorization.substring(7).trim();
                channel = "bearer";
            } else {
                channel = "bearer-invalid";
            }
        } else {
            Cookie sessionCookie = findCookie(request, SESSION_COOKIE);
            if (sessionCookie != null && sessionCookie.getValue() != null && !sessionCookie.getValue().isBlank()) {
                rawToken = sessionCookie.getValue();
                channel = "cookie";
            }
        }

        AuthPrincipal principal = rawToken == null ? null : sessionService.authenticate(rawToken);
        if (principal != null) {
            if ("cookie".equals(channel) && isUnsafeMethod(request.getMethod())
                    && path.startsWith("/api/v1/") && !path.startsWith("/api/v1/auth/login")
                    && !isCsrfValid(request)) {
                writeError(response, HttpStatus.FORBIDDEN, "FORBIDDEN", "CSRF 校验失败");
                return;
            }
            request.setAttribute(PRINCIPAL_ATTRIBUTE, principal);
            filterChain.doFilter(request, response);
            return;
        }

        if (requiresAuthentication(path)) {
            writeError(response, HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", "未登录或会话已过期");
            return;
        }
        filterChain.doFilter(request, response);
    }

    private static boolean requiresAuthentication(String path) {
        return path.equals("/api/v1/auth/me")
                || path.equals("/api/v1/auth/logout")
                || path.startsWith("/api/v1/cart/")
                || path.equals("/api/v1/addresses")
                || path.startsWith("/api/v1/addresses/")
                || path.equals("/api/v1/orders")
                || path.startsWith("/api/v1/orders/");
    }

    private static boolean isUnsafeMethod(String method) {
        return !("GET".equalsIgnoreCase(method)
                || "HEAD".equalsIgnoreCase(method)
                || "OPTIONS".equalsIgnoreCase(method));
    }

    private static boolean isCsrfValid(HttpServletRequest request) {
        String header = request.getHeader(CSRF_HEADER);
        Cookie cookie = findCookie(request, CSRF_COOKIE);
        if (header == null || header.isBlank() || cookie == null || cookie.getValue() == null
                || cookie.getValue().isBlank()) {
            return false;
        }
        return MessageDigest.isEqual(
                header.trim().getBytes(StandardCharsets.UTF_8),
                cookie.getValue().trim().getBytes(StandardCharsets.UTF_8));
    }

    private static Cookie findCookie(HttpServletRequest request, String name) {
        Cookie[] cookies = request.getCookies();
        if (cookies == null) {
            return null;
        }
        for (Cookie cookie : cookies) {
            if (name.equals(cookie.getName())) {
                return cookie;
            }
        }
        return null;
    }

    private void writeError(
            HttpServletResponse response, HttpStatus status, String code, String message) throws IOException {
        response.setStatus(status.value());
        response.setCharacterEncoding(StandardCharsets.UTF_8.name());
        response.setContentType("application/json;charset=UTF-8");
        objectMapper.writeValue(response.getWriter(), ApiResponse.error(code, message));
    }
}
