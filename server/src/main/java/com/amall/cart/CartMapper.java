package com.amall.cart;

import com.amall.cart.dto.CartExistingRow;
import com.amall.cart.dto.CartItemRow;
import com.amall.cart.dto.CartSkuRow;
import java.util.List;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

@Mapper
public interface CartMapper {

    @Options(flushCache = Options.FlushCachePolicy.TRUE, useCache = false)
    @Select("SELECT s.id AS sku_id, s.product_id AS product_id, p.name AS product_name, "
            + "s.spec_name AS spec_name, s.price_cent AS price_cent, s.stock AS stock, "
            + "s.status AS sku_status, p.status AS product_status, c.enabled AS category_enabled "
            + "FROM product_skus s JOIN products p ON p.id = s.product_id "
            + "JOIN categories c ON c.id = p.category_id WHERE s.id = #{skuId} FOR UPDATE")
    CartSkuRow selectSkuForUpdate(@Param("skuId") long skuId);

    @Options(flushCache = Options.FlushCachePolicy.TRUE, useCache = false)
    @Select("SELECT id, sku_id, quantity FROM cart_items "
            + "WHERE user_id = #{userId} AND sku_id = #{skuId} FOR UPDATE")
    CartExistingRow selectExistingForUpdate(
            @Param("userId") long userId, @Param("skuId") long skuId);

    @Options(flushCache = Options.FlushCachePolicy.TRUE, useCache = false)
    @Select("SELECT id, sku_id, quantity FROM cart_items "
            + "WHERE id = #{id} AND user_id = #{userId} FOR UPDATE")
    CartExistingRow selectItemForUpdate(
            @Param("id") long id, @Param("userId") long userId);

    @Insert("INSERT INTO cart_items (user_id, sku_id, quantity) "
            + "VALUES (#{userId}, #{skuId}, #{quantity})")
    int insertItem(
            @Param("userId") long userId,
            @Param("skuId") long skuId,
            @Param("quantity") int quantity);

    @Update("UPDATE cart_items SET quantity = #{quantity} "
            + "WHERE id = #{id} AND user_id = #{userId}")
    int updateItemQuantity(
            @Param("id") long id, @Param("userId") long userId, @Param("quantity") int quantity);

    @Delete("DELETE FROM cart_items WHERE id = #{id} AND user_id = #{userId}")
    int deleteItem(@Param("id") long id, @Param("userId") long userId);

    @Options(flushCache = Options.FlushCachePolicy.TRUE, useCache = false)
    @Select("SELECT ci.id, ci.sku_id, s.product_id, p.name AS product_name, "
            + "s.spec_name, p.cover_url, s.price_cent, s.stock, ci.quantity, "
            + "p.status AS product_status, s.status AS sku_status, c.enabled AS category_enabled "
            + "FROM cart_items ci "
            + "JOIN product_skus s ON s.id = ci.sku_id "
            + "JOIN products p ON p.id = s.product_id "
            + "JOIN categories c ON c.id = p.category_id "
            + "WHERE ci.user_id = #{userId} ORDER BY ci.id ASC")
    List<CartItemRow> selectCartItems(@Param("userId") long userId);
}
