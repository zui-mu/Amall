import 'package:get/get.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/api_client.dart';
import '../auth/auth_http_client.dart';
import '../auth/session_controller.dart';
import '../cart/cart_controller.dart';
import '../orders/address.dart';
import '../orders/address_page.dart';
import '../orders/address_repository.dart';
import '../orders/order_controller.dart';
import '../orders/order_list_page.dart';
import '../orders/order_models.dart';
import '../orders/order_repository.dart';

class MinePage extends StatefulWidget {
  const MinePage({
    super.key,
    required this.sessionController,
    this.cartController,
    this.addressRepository,
    this.orderController,
  });

  final SessionController sessionController;
  final CartController? cartController;
  final AddressRepository? addressRepository;
  final OrderController? orderController;

  @override
  State<MinePage> createState() => _MinePageState();
}

class _MinePageState extends State<MinePage> {
  Address? _selectedAddress;
  int? _selectedAddressOwnerId;

  SessionController get sessionController => widget.sessionController;

  Future<void> _openLogin(BuildContext context) async {
    await Navigator.of(context).pushNamed(AppRoutes.login);
  }

  Future<bool> _confirmAndLogout(
    BuildContext context, {
    required String title,
    required String content,
    String confirmLabel = '确认退出',
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('logout-dialog'),
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            key: const Key('logout-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const Key('logout-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
    final success = await sessionController.logout();
    if (!context.mounted) return false;
    if (!success) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(sessionController.errorMessage.value ?? '退出登录失败，请重试'),
          ),
        );
    } else {
      widget.cartController?.clearLocal();
      widget.orderController?.clearLocal();
      if (mounted) {
        setState(() {
          _selectedAddress = null;
          _selectedAddressOwnerId = null;
        });
      }
    }
    return success;
  }

  Future<void> _openOrders(BuildContext context, String? status) async {
    if (!sessionController.isAuthenticated) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('请先登录后查看订单')));
      return;
    }
    OrderController? temporary;
    final controller =
        widget.orderController ??
        (temporary = OrderController(
          repository: DioOrderRepository(
            AuthHttpClient(sessionController: sessionController),
          ),
          sessionController: sessionController,
        ));
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => OrderListPage(
          orderController: controller,
          initialStatus: status,
        ),
      ),
    );
    temporary?.dispose();
  }

  Future<void> _switchAccount(BuildContext context) async {
    final success = await _confirmAndLogout(
      context,
      title: '切换账号',
      content: '将退出当前账号并前往登录页，是否继续？',
      confirmLabel: '退出并切换',
    );
    if (success && context.mounted) {
      await _openLogin(context);
    }
  }

  Future<void> _openAddresses(BuildContext context, {required bool selection}) async {
    final currentUser = sessionController.user.value;
    if (!sessionController.isAuthenticated || currentUser == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('请先登录后使用收货地址')));
      return;
    }
    final repository =
        widget.addressRepository ??
        DioAddressRepository(
          AuthHttpClient(sessionController: sessionController),
        );
    final selectedId = selection && _selectedAddressOwnerId == currentUser.id
        ? _selectedAddress?.id
        : null;
    final result = await Navigator.of(context).push<Address>(
      MaterialPageRoute(
        builder: (_) => AddressPage(
          repository: repository,
          selectionMode: selection,
          selectedAddressId: selectedId,
        ),
      ),
    );
    if (!mounted || !selection || result == null) return;
    setState(() {
      _selectedAddress = result;
      _selectedAddressOwnerId = currentUser.id;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final status = sessionController.status.value;
      final currentUser = sessionController.user.value;
      final selectedAddress =
          currentUser != null && _selectedAddressOwnerId == currentUser.id
          ? _selectedAddress
          : null;
      return SingleChildScrollView(
        key: const Key('mine-scroll'),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0x14000000)),
                  ),
                  child: status == SessionStatus.restoring
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 18),
                          child: Center(
                            child: CircularProgressIndicator(
                              key: Key('mine-restoring'),
                            ),
                          ),
                        )
                      : currentUser == null
                      ? Row(
                          children: [
                            CircleAvatar(
                              radius: 34,
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
                              child: Icon(
                                Icons.person_outline_rounded,
                                size: 38,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '游客',
                                    key: const Key('mine-guest-label'),
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '登录后可同步购物车与订单',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton(
                              key: const Key('mine-login-button'),
                              onPressed: () => _openLogin(context),
                              child: const Text('去登录'),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            CircleAvatar(
                              radius: 34,
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
                              backgroundImage:
                                  currentUser.avatarUrl.isNotEmpty &&
                                      resolveResourceUrl(currentUser.avatarUrl)
                                          .isNotEmpty
                                  ? NetworkImage(
                                      resolveResourceUrl(currentUser.avatarUrl),
                                    )
                                  : null,
                              child: currentUser.avatarUrl.isEmpty
                                  ? Icon(
                                      Icons.person_rounded,
                                      size: 38,
                                      color: theme.colorScheme.primary,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    currentUser.nickname,
                                    key: const Key('mine-user-nickname'),
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '账号：${currentUser.account}',
                                    key: const Key('mine-user-account'),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0x14000000)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 20,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '个人中心',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        currentUser == null
                            ? '登录后可查看账号信息，退出后可切换演示账号。'
                            : '当前为课程演示账号，退出后可登录另一个演示账号。',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (currentUser != null) ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                key: const Key('mine-switch-account'),
                                onPressed: sessionController.isLoggingOut.value
                                    ? null
                                    : () => _switchAccount(context),
                                child: const Text('切换账号'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton(
                                key: const Key('mine-logout-button'),
                                onPressed: sessionController.isLoggingOut.value
                                    ? null
                                    : () => _confirmAndLogout(
                                        context,
                                        title: '确认退出登录？',
                                        content: '退出后需要重新登录才能查看账号信息。',
                                      ),
                                child: const Text('退出登录'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  key: const Key('mine-orders-card'),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0x14000000)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 20,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '我的订单',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          OutlinedButton(
                            key: const Key('mine-orders-all'),
                            onPressed: () => _openOrders(context, null),
                            child: const Text('全部订单'),
                          ),
                          OutlinedButton(
                            key: const Key('mine-orders-pending-payment'),
                            onPressed: () => _openOrders(
                              context,
                              OrderStatus.pendingPayment,
                            ),
                            child: const Text('待付款'),
                          ),
                          OutlinedButton(
                            key: const Key('mine-orders-pending-receipt'),
                            onPressed: () => _openOrders(
                              context,
                              OrderStatus.pendingReceipt,
                            ),
                            child: const Text('待收货'),
                          ),
                          OutlinedButton(
                            key: const Key('mine-orders-completed'),
                            onPressed: () => _openOrders(
                              context,
                              OrderStatus.completed,
                            ),
                            child: const Text('已完成'),
                          ),
                          OutlinedButton(
                            key: const Key('mine-orders-cancelled'),
                            onPressed: () => _openOrders(
                              context,
                              OrderStatus.cancelled,
                            ),
                            child: const Text('已取消'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  key: const Key('mine-address-card'),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0x14000000)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 20,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '收货地址',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        selectedAddress == null
                            ? '暂未选择收货地址'
                            : '${selectedAddress.recipient} ${selectedAddress.phone}\n${selectedAddress.fullAddress}',
                        key: const Key('mine-selected-address'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              key: const Key('mine-address-select'),
                              onPressed: () =>
                                  _openAddresses(context, selection: true),
                              child: const Text('选择地址'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              key: const Key('mine-address-manage'),
                              onPressed: () =>
                                  _openAddresses(context, selection: false),
                              child: const Text('管理地址'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
