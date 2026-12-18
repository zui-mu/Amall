import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/price_formatter.dart';
import 'order_actions.dart';
import 'order_controller.dart';
import 'order_models.dart';

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({
    super.key,
    required this.orderId,
    required this.orderController,
  });

  final int orderId;
  final OrderController orderController;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  OrderModel? _order;
  bool _loading = true;
  bool _acting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final cached = widget.orderController.cachedOrder(widget.orderId);
    if (cached != null) {
      _order = cached;
      _loading = false;
    }
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    if (_order == null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final result = await widget.orderController.fetchDetail(
      widget.orderId,
      refresh: true,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result != null) {
        _order = result;
        _error = null;
      } else {
        _error = widget.orderController.errorMessage.value ?? '订单加载失败';
      }
    });
  }

  Future<void> _runAction(Future<OrderModel?> Function() action) async {
    if (_acting) return;
    setState(() {
      _acting = true;
      _error = null;
    });
    final updated = await action();
    if (!mounted) return;
    setState(() {
      _acting = false;
      if (updated != null) {
        _order = updated;
        _error = null;
      } else {
        _error = widget.orderController.errorMessage.value ?? '订单操作失败';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('订单详情'),
        actions: [
          IconButton(
            key: const Key('order-detail-refresh'),
            tooltip: '刷新',
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading && _order == null) {
      return const Center(
        child: CircularProgressIndicator(key: Key('order-detail-loading')),
      );
    }
    final order = _order;
    if (order == null) {
      return Center(
        key: const Key('order-detail-error'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error ?? '订单加载失败'),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('order-detail-retry'),
              onPressed: _refresh,
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }
    final busy = _acting || widget.orderController.isBusy(order.id);
    return SingleChildScrollView(
      key: const Key('order-detail-scroll'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  orderStatusLabel(order.status),
                  key: const Key('order-detail-status'),
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text('订单编号：${order.orderNo}', key: const Key('order-detail-no')),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _infoCard(
            theme,
            [
              _line('创建时间', formatOrderDateTime(order.createdAt), const Key('order-detail-created')),
              if (order.paidAt != null)
                _line('支付时间', formatOrderDateTime(order.paidAt), const Key('order-detail-paid')),
              if (order.cancelledAt != null)
                _line('取消时间', formatOrderDateTime(order.cancelledAt), const Key('order-detail-cancelled')),
              if (order.completedAt != null)
                _line('完成时间', formatOrderDateTime(order.completedAt), const Key('order-detail-completed')),
            ],
          ),
          const SizedBox(height: 10),
          _infoCard(
            theme,
            [
              Text(
                '收货地址',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                '${order.recipient}  ${order.phone}',
                key: const Key('order-detail-address-contact'),
              ),
              const SizedBox(height: 4),
              Text(order.fullAddress, key: const Key('order-detail-address')),
            ],
          ),
          const SizedBox(height: 10),
          Text('商品明细', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          for (final item in order.items) _itemCard(theme, item),
          const SizedBox(height: 8),
          _infoCard(
            theme,
            [
              _amountLine('商品总金额', formatPrice(order.goodsAmountCent), const Key('order-detail-goods-amount')),
              _amountLine('运费', formatPrice(order.shippingFeeCent), const Key('order-detail-shipping-fee')),
              _amountLine(
                '应付金额',
                formatPrice(order.payableAmountCent),
                const Key('order-detail-payable'),
                emphasize: true,
              ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _error!,
                key: const Key('order-detail-error-message'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          if (order.status == OrderStatus.pendingPayment) ...[
            FilledButton(
              key: const Key('order-detail-pay'),
              onPressed: busy
                  ? null
                  : () => _runAction(
                      () => showMockPayDialog(context, widget.orderController, order),
                    ),
              child: const Text('模拟支付'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('order-detail-cancel'),
              onPressed: busy
                  ? null
                  : () => _runAction(
                      () => showCancelOrderDialog(context, widget.orderController, order),
                    ),
              child: const Text('取消订单'),
            ),
          ] else if (order.status == OrderStatus.pendingReceipt) ...[
            FilledButton(
              key: const Key('order-detail-confirm'),
              onPressed: busy
                  ? null
                  : () => _runAction(
                      () => showConfirmReceiptDialog(context, widget.orderController, order),
                    ),
              child: const Text('确认收货'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoCard(ThemeData theme, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x14000000)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  Widget _line(String label, String value, Key key) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label),
          const Spacer(),
          Text(value, key: key),
        ],
      ),
    );
  }

  Widget _amountLine(String label, String value, Key key, {bool emphasize = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label),
          const Spacer(),
          Text(
            value,
            key: key,
            style: emphasize ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 18) : null,
          ),
        ],
      ),
    );
  }

  Widget _itemCard(ThemeData theme, OrderItemView item) {
    final imageUrl = resolveResourceUrl(item.coverUrl);
    return Container(
      key: Key('order-detail-item-${item.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x14000000)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 48,
              height: 48,
              child: imageUrl.isEmpty
                  ? const Icon(Icons.image_not_supported_outlined)
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.image_not_supported_outlined),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.productName, style: theme.textTheme.titleSmall),
                Text('${item.specName} × ${item.quantity}'),
                Text('单价 ${formatPrice(item.unitPriceCent)}'),
              ],
            ),
          ),
          Text(formatPrice(item.subtotalCent)),
        ],
      ),
    );
  }
}
