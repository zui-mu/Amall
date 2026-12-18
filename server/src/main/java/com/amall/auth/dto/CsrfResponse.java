package com.amall.auth.dto;

public record CsrfResponse(String csrfToken, String headerName) {
}
