import 'dart:async';

import 'package:get/get.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/price_formatter.dart';
import 'order_actions.dart';
import 'order_controller.dart';
import 'order_detail_page.dart';
import 'order_models.dart';

class OrderListPage extends StatefulWidget {
  const OrderListPage({
    super.key,
    required this.orderController,
    this.initialStatus,
  });

  final OrderController orderController;
  final String? initialStatus;

  @override
  State<OrderListPage> createState() => _OrderListPageState();
}

class _OrderListPageState extends State<OrderListPage> {
  OrderController get _controller => widget.orderController;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.loadOrders(status: widget.initialStatus));
  }

  Future<void> _refresh() => _controller.loadOrders(
    status: _controller.currentStatus.value,
    updateStatus: false,
  );

  Future<void> _afterAction(Future<OrderModel?> Function() action) async {
    final updated = await action();
    if (!mounted) return;
    if (updated != null) {
      await _refresh();
    } else {
      setState(() {});
    }
  }

  Future<void> _openDetail(OrderModel order) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderDetailPage(
          orderId: order.id,
          orderController: _controller,
        ),
      ),
    );
    if (mounted) {
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的订单'),
        actions: [
          IconButton(
            key: const Key('order-list-refresh'),
            tooltip: '刷新',
            onPressed: _controller.isLoading.value ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final controller = _controller;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip('全部', null, 'order-filter-all'),
                      _filterChip('待付款', OrderStatus.pendingPayment, 'order-filter-pending-payment'),
                      _filterChip('待收货', OrderStatus.pendingReceipt, 'order-filter-pending-receipt'),
                      _filterChip('已完成', OrderStatus.completed, 'order-filter-completed'),
                      _filterChip('已取消', OrderStatus.cancelled, 'order-filter-cancelled'),
                    ],
                  ),
                ),
              ),
              if (controller.errorMessage.value != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    controller.errorMessage.value!,
                    key: const Key('order-list-error'),
                    style: TextStyle(color: theme.colorScheme.onErrorContainer),
                  ),
                ),
              Expanded(
                child: _buildList(context, controller),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _filterChip(String label, String? status, String key) {
    final selected = (_controller.currentStatus.value ?? '') == (status ?? '');
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        key: Key(key),
        label: Text(label),
        selected: selected,
        onSelected: (_) => unawaited(_controller.loadOrders(status: status)),
      ),
    );
  }

  Widget _buildList(BuildContext context, OrderController controller) {
    final orders = controller.orders;
    if (controller.isLoading.value && orders.isEmpty) {
      return const Center(child: CircularProgressIndicator(key: Key('order-list-loading')));
    }
    if (orders.isEmpty) {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator(key: Key('order-list-loading')));
      }
      return Center(
        key: const Key('order-list-empty'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_long_outlined, size: 48),
            const SizedBox(height: 10),
            const Text('暂无相关订单'),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('order-list-retry'),
              onPressed: _refresh,
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      key: const Key('order-list'),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      itemCount: orders.length + (controller.hasMore.value ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= orders.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: OutlinedButton(
                key: const Key('order-load-more'),
                onPressed: controller.isLoadingMore.value
                    ? null
                    : () => unawaited(controller.loadMore()),
                child: Text(controller.isLoadingMore.value ? '加载中...' : '加载更多订单'),
              ),
            ),
          );
        }
        return _orderCard(context, controller, orders[index]);
      },
    );
  }

  Widget _orderCard(BuildContext context, OrderController controller, OrderModel order) {
    final theme = Theme.of(context);
    final busy = controller.isBusy(order.id);
    return Container(
      key: Key('order-card-${order.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x14000000)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.orderNo,
                  key: Key('order-no-${order.id}'),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Container(
                key: Key('order-status-${order.id}'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(orderStatusLabel(order.status), style: theme.textTheme.labelMedium),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            formatOrderDateTime(order.createdAt),
            key: Key('order-created-${order.id}'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          for (final item in order.items) _itemRow(theme, order, item),
          const SizedBox(height: 4),
          Row(
            children: [
              Text('共 ${order.items.fold<int>(0, (sum, item) => sum + item.quantity)} 件'),
              const Spacer(),
              Text(
                '实付 ${formatPrice(order.payableAmountCent)}',
                key: Key('order-amount-${order.id}'),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (order.status == OrderStatus.pendingPayment) ...[
                FilledButton.tonal(
                  key: Key('order-pay-${order.id}'),
                  onPressed: busy
                      ? null
                      : () => _afterAction(
                          () => showMockPayDialog(context, controller, order),
                        ),
                  child: const Text('模拟支付'),
                ),
                OutlinedButton(
                  key: Key('order-cancel-${order.id}'),
                  onPressed: busy
                      ? null
                      : () => _afterAction(
                          () => showCancelOrderDialog(context, controller, order),
                        ),
                  child: const Text('取消订单'),
                ),
              ],
              if (order.status == OrderStatus.pendingReceipt)
                FilledButton.tonal(
                  key: Key('order-confirm-${order.id}'),
                  onPressed: busy
                      ? null
                      : () => _afterAction(
                          () => showConfirmReceiptDialog(context, controller, order),
                        ),
                  child: const Text('确认收货'),
                ),
              OutlinedButton(
                key: Key('order-detail-${order.id}'),
                onPressed: () => _openDetail(order),
                child: const Text('查看详情'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _itemRow(ThemeData theme, OrderModel order, OrderItemView item) {
    final imageUrl = resolveResourceUrl(item.coverUrl);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              width: 40,
              height: 40,
              child: imageUrl.isEmpty
                  ? const Icon(Icons.image_not_supported_outlined, size: 20)
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.image_not_supported_outlined, size: 20),
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${item.productName} · ${item.specName} × ${item.quantity}',
              key: Key('order-item-${order.id}-${item.id}'),
              style: theme.textTheme.bodyMedium,
            ),
          ),
          Text(formatPrice(item.subtotalCent)),
        ],
      ),
    );
  }
}
