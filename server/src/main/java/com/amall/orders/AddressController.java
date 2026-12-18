package com.amall.orders;

import com.amall.auth.SessionAuthFilter;
import com.amall.auth.dto.AuthPrincipal;
import com.amall.common.ApiResponse;
import com.amall.common.BusinessException;
import com.amall.common.ValidationException;
import com.amall.orders.dto.Address;
import com.amall.orders.dto.AddressRequest;
import jakarta.servlet.http.HttpServletRequest;
import java.util.List;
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
@RequestMapping("/api/v1/addresses")
public class AddressController {

    private final AddressService addressService;

    public AddressController(AddressService addressService) {
        this.addressService = addressService;
    }

    @GetMapping
    public ApiResponse<List<Address>> list(HttpServletRequest request) {
        return ApiResponse.ok("查询成功", addressService.list(requirePrincipal(request).user().id()));
    }

    @PostMapping
    public ApiResponse<Address> create(
            HttpServletRequest request, @RequestBody AddressRequest body) {
        return ApiResponse.ok("地址已保存", addressService.create(requirePrincipal(request).user().id(), body));
    }

    @PatchMapping("/{id}")
    public ApiResponse<Address> update(
            HttpServletRequest request,
            @PathVariable("id") Long id,
            @RequestBody AddressRequest body) {
        long addressId = requireId(id);
        return ApiResponse.ok(
                "地址已更新",
                addressService.update(requirePrincipal(request).user().id(), addressId, body));
    }

    @DeleteMapping("/{id}")
    public ApiResponse<Void> delete(HttpServletRequest request, @PathVariable("id") Long id) {
        long addressId = requireId(id);
        addressService.delete(requirePrincipal(request).user().id(), addressId);
        return ApiResponse.ok("地址已删除", null);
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
