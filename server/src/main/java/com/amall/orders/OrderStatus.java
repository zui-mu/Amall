package com.amall.orders;

import java.util.Set;

public final class OrderStatus {

    public static final String PENDING_PAYMENT = "PENDING_PAYMENT";
    public static final String PENDING_RECEIPT = "PENDING_RECEIPT";
    public static final String COMPLETED = "COMPLETED";
    public static final String CANCELLED = "CANCELLED";
    public static final Set<String> ALL = Set.of(PENDING_PAYMENT, PENDING_RECEIPT, COMPLETED, CANCELLED);

    private OrderStatus() {
    }

    public static boolean isValid(String status) {
        return status != null && ALL.contains(status);
    }
}
