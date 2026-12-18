package com.amall.cart;

import com.amall.auth.SessionAuthFilter;
import com.amall.auth.dto.AuthPrincipal;
import com.amall.cart.dto.CartAddRequest;
import com.amall.cart.dto.CartUpdateRequest;
import com.amall.cart.dto.CartView;
import com.amall.common.ApiResponse;
import com.amall.common.BusinessException;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/cart/items")
public class CartController {

    private final CartService cartService;

    public CartController(CartService cartService) {
        this.cartService = cartService;
    }

    @GetMapping
    public ApiResponse<CartView> list(HttpServletRequest request) {
        return ApiResponse.ok("查询成功", cartService.getCart(requirePrincipal(request).user().id()));
    }

    @PostMapping
    public ApiResponse<CartView> add(
            HttpServletRequest request, @RequestBody CartAddRequest body) {
        return ApiResponse.ok(
                "已加入购物车",
                cartService.addItem(requirePrincipal(request).user().id(), body));
    }

    @PatchMapping("/{id}")
    public ApiResponse<CartView> update(
            HttpServletRequest request,
            @PathVariable("id") Long id,
            @RequestBody CartUpdateRequest body) {
        long itemId = requireId(id);
        return ApiResponse.ok(
                "已更新购物车",
                cartService.updateQuantity(requirePrincipal(request).user().id(), itemId, body));
    }

    @DeleteMapping("/{id}")
    public ApiResponse<CartView> delete(
            HttpServletRequest request, @PathVariable("id") Long id) {
        long itemId = requireId(id);
        return ApiResponse.ok(
                "已删除购物车商品",
                cartService.deleteItem(requirePrincipal(request).user().id(), itemId));
    }

    private static long requireId(Long id) {
        if (id == null || id <= 0) {
            throw new com.amall.common.ValidationException("id: 必须大于 0 的整数");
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
