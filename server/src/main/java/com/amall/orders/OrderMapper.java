package com.amall.orders;

import com.amall.orders.dto.OrderCartRow;
import com.amall.orders.dto.OrderItemRow;
import com.amall.orders.dto.OrderRow;
import com.amall.orders.dto.OrderSkuRow;
import java.time.LocalDateTime;
import java.util.List;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface OrderMapper {

    OrderRow selectOrderByUserAndKey(
            @Param("userId") long userId, @Param("requestKey") String requestKey);

    OrderRow selectOrderByUserAndKeyForUpdate(
            @Param("userId") long userId, @Param("requestKey") String requestKey);

    List<OrderCartRow> selectCartRows(
            @Param("userId") long userId, @Param("ids") List<Long> ids);

    List<OrderCartRow> selectCartRowsForUpdate(
            @Param("userId") long userId, @Param("ids") List<Long> ids);

    OrderSkuRow selectSku(@Param("skuId") long skuId);

    OrderSkuRow selectSkuForUpdate(@Param("skuId") long skuId);

    int deductStock(@Param("skuId") long skuId, @Param("quantity") int quantity);

    int restoreStock(@Param("skuId") long skuId, @Param("quantity") int quantity);

    int insertOrder(OrderRow order);

    int insertOrderItem(OrderItemRow item);

    int deleteCartItems(@Param("userId") long userId, @Param("ids") List<Long> ids);

    OrderRow selectOrderByIdAndUser(@Param("id") long id, @Param("userId") long userId);

    OrderRow selectOrderByIdAndUserForUpdate(
            @Param("id") long id, @Param("userId") long userId);

    List<OrderItemRow> selectOrderItems(@Param("orderId") long orderId);

    long countOrders(@Param("userId") long userId, @Param("status") String status);

    List<OrderRow> selectOrders(
            @Param("userId") long userId,
            @Param("status") String status,
            @Param("limit") int limit,
            @Param("offset") long offset);

    int markPaid(
            @Param("id") long id,
            @Param("userId") long userId,
            @Param("time") LocalDateTime time);

    int markCancelled(
            @Param("id") long id,
            @Param("userId") long userId,
            @Param("time") LocalDateTime time);

    int markCompleted(
            @Param("id") long id,
            @Param("userId") long userId,
            @Param("time") LocalDateTime time);
}
