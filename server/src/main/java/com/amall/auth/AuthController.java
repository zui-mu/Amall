package com.amall.auth;

import com.amall.auth.dto.AuthPrincipal;
import com.amall.auth.dto.CsrfResponse;
import com.amall.auth.dto.LoginRequest;
import com.amall.auth.dto.LoginResponse;
import com.amall.auth.dto.LoginResult;
import com.amall.auth.dto.UserInfo;
import com.amall.common.ApiResponse;
import com.amall.common.BusinessException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.validation.Valid;
import java.time.Duration;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseCookie;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {

    private static final Duration SESSION_MAX_AGE = Duration.ofDays(7);
    private static final Duration CSRF_MAX_AGE = Duration.ofHours(24);

    private final SessionService sessionService;
    private final boolean cookieSecure;

    public AuthController(
            SessionService sessionService,
            @Value("${amall.auth.cookie-secure:false}") boolean cookieSecure) {
        this.sessionService = sessionService;
        this.cookieSecure = cookieSecure;
    }

    @PostMapping("/login")
    public ApiResponse<LoginResponse> login(
            @Valid @RequestBody LoginRequest request,
            @RequestHeader(value = SessionAuthFilter.CLIENT_PLATFORM_HEADER, required = false) String platform,
            HttpServletResponse response) {
        LoginResult result = sessionService.login(request.account(), request.password());
        boolean web = "web".equalsIgnoreCase(platform == null ? "" : platform.trim());
        if (web) {
            response.addHeader(
                    HttpHeaders.SET_COOKIE,
                    ResponseCookie.from(SessionAuthFilter.SESSION_COOKIE, result.token())
                            .httpOnly(true)
                            .secure(cookieSecure)
                            .sameSite("Lax")
                            .path("/")
                            .maxAge(SESSION_MAX_AGE)
                            .build()
                            .toString());
        }
        LoginResponse payload = new LoginResponse(
                web ? null : result.token(), result.expiresAt(), result.user());
        return ApiResponse.ok("登录成功", payload);
    }

    @GetMapping("/me")
    public ApiResponse<UserInfo> me(HttpServletRequest request) {
        AuthPrincipal principal = requirePrincipal(request);
        return ApiResponse.ok("查询成功", principal.user());
    }

    @PostMapping("/logout")
    public ApiResponse<Void> logout(HttpServletRequest request, HttpServletResponse response) {
        AuthPrincipal principal = requirePrincipal(request);
        sessionService.logout(principal.sessionId());
        response.addHeader(
                HttpHeaders.SET_COOKIE,
                ResponseCookie.from(SessionAuthFilter.SESSION_COOKIE, "")
                        .httpOnly(true)
                        .secure(cookieSecure)
                        .sameSite("Lax")
                        .path("/")
                        .maxAge(Duration.ZERO)
                        .build()
                        .toString());
        return ApiResponse.ok("已退出登录", null);
    }

    @GetMapping("/csrf")
    public ApiResponse<CsrfResponse> csrf(HttpServletResponse response) {
        String token = SessionService.randomToken();
        response.addHeader(
                HttpHeaders.SET_COOKIE,
                ResponseCookie.from(SessionAuthFilter.CSRF_COOKIE, token)
                        .httpOnly(false)
                        .secure(cookieSecure)
                        .sameSite("Lax")
                        .path("/")
                        .maxAge(CSRF_MAX_AGE)
                        .build()
                        .toString());
        return ApiResponse.ok("查询成功", new CsrfResponse(token, SessionAuthFilter.CSRF_HEADER));
    }

    private static AuthPrincipal requirePrincipal(HttpServletRequest request) {
        Object attribute = request.getAttribute(SessionAuthFilter.PRINCIPAL_ATTRIBUTE);
        if (attribute instanceof AuthPrincipal principal) {
            return principal;
        }
        throw new BusinessException(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", "未登录或会话已过期");
    }
}
