package com.amall.cart;

import com.amall.cart.dto.CartAddRequest;
import com.amall.cart.dto.CartExistingRow;
import com.amall.cart.dto.CartItemRow;
import com.amall.cart.dto.CartItemView;
import com.amall.cart.dto.CartSkuRow;
import com.amall.cart.dto.CartUpdateRequest;
import com.amall.cart.dto.CartView;
import com.amall.common.BusinessException;
import com.amall.common.ValidationException;
import java.util.ArrayList;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class CartService {

    private final CartMapper cartMapper;

    public CartService(CartMapper cartMapper) {
        this.cartMapper = cartMapper;
    }

    @Transactional(readOnly = true)
    public CartView getCart(long userId) {
        return buildView(cartMapper.selectCartItems(userId));
    }

    @Transactional
    public CartView addItem(long userId, CartAddRequest request) {
        if (request == null || request.skuId() == null || request.skuId() <= 0) {
            throw new ValidationException("skuId: 必须大于 0 的整数");
        }
        int quantity = requireQuantity(request.quantity());
        CartSkuRow sku = requireAvailableSku(request.skuId());
        CartExistingRow existing = cartMapper.selectExistingForUpdate(userId, request.skuId());
        long combined = (existing == null ? 0L : existing.getQuantity()) + quantity;
        if (combined > sku.getStock()) {
            throw new BusinessException(HttpStatus.CONFLICT, "OUT_OF_STOCK", "购物车数量超过库存");
        }
        if (existing == null) {
            cartMapper.insertItem(userId, request.skuId(), quantity);
        } else {
            cartMapper.updateItemQuantity(existing.getId(), userId, (int) combined);
        }
        return buildView(cartMapper.selectCartItems(userId));
    }

    @Transactional
    public CartView updateQuantity(long userId, long itemId, CartUpdateRequest request) {
        if (itemId <= 0) {
            throw new ValidationException("id: 必须大于 0 的整数");
        }
        int quantity = requireQuantity(request == null ? null : request.quantity());
        CartExistingRow existing = cartMapper.selectItemForUpdate(itemId, userId);
        if (existing == null) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "购物车商品不存在");
        }
        CartSkuRow sku = requireAvailableSku(existing.getSkuId());
        if (quantity > sku.getStock()) {
            throw new BusinessException(HttpStatus.CONFLICT, "OUT_OF_STOCK", "购物车数量超过库存");
        }
        cartMapper.updateItemQuantity(itemId, userId, quantity);
        return buildView(cartMapper.selectCartItems(userId));
    }

    @Transactional
    public CartView deleteItem(long userId, long itemId) {
        if (itemId <= 0) {
            throw new ValidationException("id: 必须大于 0 的整数");
        }
        int deleted = cartMapper.deleteItem(itemId, userId);
        if (deleted == 0) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "购物车商品不存在");
        }
        return buildView(cartMapper.selectCartItems(userId));
    }

    private int requireQuantity(Integer quantity) {
        if (quantity == null || quantity < 1) {
            throw new ValidationException("quantity: 必须大于等于 1");
        }
        return quantity;
    }

    private CartSkuRow requireAvailableSku(long skuId) {
        CartSkuRow sku = cartMapper.selectSkuForUpdate(skuId);
        if (sku == null) {
            throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "商品规格不存在");
        }
        boolean onSale = "ON_SALE".equals(sku.getProductStatus())
                && "ON_SALE".equals(sku.getSkuStatus())
                && sku.isCategoryEnabled();
        if (!onSale) {
            throw new BusinessException(HttpStatus.CONFLICT, "SKU_UNAVAILABLE", "商品已下架或暂不可售");
        }
        if (sku.getStock() <= 0) {
            throw new BusinessException(HttpStatus.CONFLICT, "OUT_OF_STOCK", "商品库存不足");
        }
        return sku;
    }

    private CartView buildView(List<CartItemRow> rows) {
        List<CartItemView> items = new ArrayList<>();
        int totalQuantity = 0;
        int totalAmountCent = 0;
        for (CartItemRow row : rows) {
            boolean available = "ON_SALE".equals(row.getProductStatus())
                    && "ON_SALE".equals(row.getSkuStatus())
                    && row.isCategoryEnabled()
                    && row.getStock() > 0;
            int subtotalCent = row.getPriceCent() * row.getQuantity();
            items.add(new CartItemView(
                    row.getId(),
                    row.getSkuId(),
                    row.getProductId(),
                    row.getProductName(),
                    row.getSpecName(),
                    row.getCoverUrl(),
                    row.getPriceCent(),
                    row.getStock(),
                    row.getQuantity(),
                    subtotalCent,
                    available,
                    row.getProductStatus(),
                    row.getSkuStatus()));
            totalQuantity += row.getQuantity();
            totalAmountCent += subtotalCent;
        }
        return new CartView(List.copyOf(items), totalQuantity, totalAmountCent);
    }
}
