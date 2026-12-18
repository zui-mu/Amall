// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../shared/price_formatter.dart';
import '../cart/cart_controller.dart';
import '../auth/session_controller.dart';
import 'order_actions.dart';
import 'order_controller.dart';
import 'order_detail_page.dart';
import 'order_models.dart';

class OrderSuccessPage extends StatefulWidget {
  const OrderSuccessPage({
    super.key,
    required this.order,
    required this.orderController,
    this.cartController,
    this.sessionController,
  });

  final OrderModel order;
  final OrderController orderController;
  final CartController? cartController;
  final SessionController? sessionController;

  @override
  State<OrderSuccessPage> createState() => _OrderSuccessPageState();
}

class _OrderSuccessPageState extends State<OrderSuccessPage> {
  late OrderModel _order;
  bool _acting = false;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
  }

  Future<void> _mockPay() async {
    if (_acting) return;
    setState(() => _acting = true);
    final updated = await showMockPayDialog(context, widget.orderController, _order);
    if (!mounted) return;
    setState(() {
      _acting = false;
      if (updated != null) _order = updated;
    });
  }

  Future<void> _viewOrder() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderDetailPage(
          orderId: _order.id,
          orderController: widget.orderController,
        ),
      ),
    );
    if (!mounted) return;
    final latest = widget.orderController.cachedOrder(_order.id);
    if (latest != null) {
      setState(() => _order = latest);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('下单成功'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          key: const Key('order-success-scroll'),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.check_circle_rounded, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                '下单成功',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              Container(
                key: const Key('order-success-card'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0x14000000)),
                ),
                child: Column(
                  children: [
                    _row('订单编号', _order.orderNo, const Key('order-success-no')),
                    const SizedBox(height: 8),
                    _row(
                      '订单状态',
                      orderStatusLabel(_order.status),
                      const Key('order-success-status'),
                    ),
                    const SizedBox(height: 8),
                    _row(
                      '应付金额',
                      formatPrice(_order.payableAmountCent),
                      const Key('order-success-payable'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text('教学演示 · 模拟支付，不会产生真实扣款'),
              const SizedBox(height: 18),
              if (_order.status == OrderStatus.pendingPayment) ...[
                FilledButton(
                  key: const Key('order-success-pay'),
                  onPressed: _acting ? null : _mockPay,
                  child: const Text('模拟支付'),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton(
                key: const Key('order-success-view'),
                onPressed: _viewOrder,
                child: const Text('查看订单'),
              ),
              const SizedBox(height: 10),
              TextButton(
                key: const Key('order-success-continue'),
                onPressed: () {
                  if (widget.cartController != null) {
                    widget.cartController!.sync();
                  }
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                child: const Text('继续逛逛'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, Key key) {
    return Row(
      children: [
        Text(label),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            key: key,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
