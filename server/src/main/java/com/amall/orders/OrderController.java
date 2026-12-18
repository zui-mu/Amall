package com.amall.orders;

import com.amall.auth.SessionAuthFilter;
import com.amall.auth.dto.AuthPrincipal;
import com.amall.common.ApiResponse;
import com.amall.common.BusinessException;
import com.amall.common.PageResult;
import com.amall.common.ValidationException;
import com.amall.orders.dto.OrderCreateRequest;
import com.amall.orders.dto.OrderPreview;
import com.amall.orders.dto.OrderPreviewRequest;
import com.amall.orders.dto.OrderView;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/orders")
public class OrderController {

    private final OrderService orderService;

    public OrderController(OrderService orderService) {
        this.orderService = orderService;
    }

    @PostMapping("/preview")
    public ApiResponse<OrderPreview> preview(
            HttpServletRequest request, @RequestBody OrderPreviewRequest body) {
        return ApiResponse.ok("预览成功", orderService.preview(requirePrincipal(request).user().id(), body));
    }

    @PostMapping
    public ApiResponse<OrderView> create(
            HttpServletRequest request,
            @RequestHeader(name = "Idempotency-Key", required = false) String idempotencyKey,
            @RequestBody OrderCreateRequest body) {
        return ApiResponse.ok(
                "下单成功",
                orderService.createOrder(requirePrincipal(request).user().id(), idempotencyKey, body));
    }

    @GetMapping
    public ApiResponse<PageResult<OrderView>> list(
            HttpServletRequest request,
            @RequestParam(name = "status", required = false) String status,
            @RequestParam(name = "page", required = false) Integer page,
            @RequestParam(name = "size", required = false) Integer size) {
        return ApiResponse.ok(
                "查询成功",
                orderService.listOrders(requirePrincipal(request).user().id(), status, page, size));
    }

    @GetMapping("/{id}")
    public ApiResponse<OrderView> detail(HttpServletRequest request, @PathVariable("id") Long id) {
        return ApiResponse.ok(
                "查询成功",
                orderService.getOrder(requirePrincipal(request).user().id(), requireId(id)));
    }

    @PostMapping("/{id}/mock-pay")
    public ApiResponse<OrderView> mockPay(HttpServletRequest request, @PathVariable("id") Long id) {
        return ApiResponse.ok(
                "模拟支付成功",
                orderService.mockPay(requirePrincipal(request).user().id(), requireId(id)));
    }

    @PostMapping("/{id}/cancel")
    public ApiResponse<OrderView> cancel(HttpServletRequest request, @PathVariable("id") Long id) {
        return ApiResponse.ok(
                "订单已取消",
                orderService.cancelOrder(requirePrincipal(request).user().id(), requireId(id)));
    }

    @PostMapping("/{id}/confirm")
    public ApiResponse<OrderView> confirm(HttpServletRequest request, @PathVariable("id") Long id) {
        return ApiResponse.ok(
                "已确认收货",
                orderService.confirmReceipt(requirePrincipal(request).user().id(), requireId(id)));
    }

    private static long requireId(Long id) {
        if (id == null || id <= 0) {
            throw new ValidationException("id: 必须大于 0 的整数");
        }
        return id;
    }

    private static AuthPrincipal requirePrincipal(HttpServletRequest request) {
        Object attribute = request.getAttribute(SessionAuthFilter.PRINCIPAL_ATTRIBUTE);
        if (attribute instanceof AuthPrincipal principal) {
            return principal;
        }
        throw new BusinessException(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", "未登录或会话已过期");
    }
}
