// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../shared/price_formatter.dart';
import 'order_controller.dart';
import 'order_models.dart';

Future<OrderModel?> showMockPayDialog(
  BuildContext context,
  OrderController controller,
  OrderModel order,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      key: const Key('mock-pay-dialog'),
      title: const Text('模拟支付'),
      content: Text(
        '教学演示，不会产生真实扣款。\n应付金额 ${formatPrice(order.payableAmountCent)}',
      ),
      actions: [
        TextButton(
          key: const Key('mock-pay-cancel'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const Key('mock-pay-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('确认支付'),
        ),
      ],
    ),
  );
  if (confirmed != true) return null;
  final updated = await controller.mockPay(order.id);
  if (!context.mounted) return updated;
  if (updated == null) {
    _showMessage(context, controller.errorMessage.value ?? '模拟支付失败');
  } else {
    _showMessage(context, '模拟支付成功，订单待收货');
  }
  return updated;
}

Future<OrderModel?> showCancelOrderDialog(
  BuildContext context,
  OrderController controller,
  OrderModel order,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      key: const Key('order-cancel-dialog'),
      title: const Text('取消订单？'),
      content: const Text('取消后将完整返还对应库存，订单不可恢复。'),
      actions: [
        TextButton(
          key: const Key('order-cancel-dismiss'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('暂不取消'),
        ),
        FilledButton(
          key: const Key('order-cancel-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('确认取消'),
        ),
      ],
    ),
  );
  if (confirmed != true) return null;
  final updated = await controller.cancelOrder(order.id);
  if (!context.mounted) return updated;
  if (updated == null) {
    _showMessage(context, controller.errorMessage.value ?? '取消订单失败');
  } else {
    _showMessage(context, '订单已取消，库存已返还');
  }
  return updated;
}

Future<OrderModel?> showConfirmReceiptDialog(
  BuildContext context,
  OrderController controller,
  OrderModel order,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      key: const Key('order-confirm-dialog'),
      title: const Text('确认收货？'),
      content: const Text('确认后订单将变为已完成。'),
      actions: [
        TextButton(
          key: const Key('order-confirm-dismiss'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const Key('order-confirm-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('确认收货'),
        ),
      ],
    ),
  );
  if (confirmed != true) return null;
  final updated = await controller.confirmOrder(order.id);
  if (!context.mounted) return updated;
  if (updated == null) {
    _showMessage(context, controller.errorMessage.value ?? '确认收货失败');
  } else {
    _showMessage(context, '已确认收货，订单已完成');
  }
  return updated;
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
