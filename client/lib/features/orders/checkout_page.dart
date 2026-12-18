import 'dart:async';

import 'package:get/get.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/api_exception.dart';
import '../../shared/price_formatter.dart';
import '../auth/auth_http_client.dart';
import '../auth/session_controller.dart';
import '../cart/cart_controller.dart';
import 'address.dart';
import 'address_page.dart';
import 'address_repository.dart';
import 'checkout_controller.dart';
import 'order_controller.dart';
import 'order_models.dart';
import 'order_repository.dart';
import 'order_success_page.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({
    super.key,
    required this.sessionController,
    required this.cartController,
    this.orderController,
    this.orderRepository,
    this.addressRepository,
    this.checkoutController,
  });

  final SessionController sessionController;
  final CartController cartController;
  final OrderController? orderController;
  final OrderRepository? orderRepository;
  final AddressRepository? addressRepository;
  final CheckoutController? checkoutController;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  late final OrderRepository _repository;
  late final AddressRepository _addressRepository;
  late final OrderController _effectiveOrderController;
  late final CheckoutController _checkout;
  late final bool _ownsCheckout;

  Address? _selectedAddress;
  bool _loadingAddresses = true;
  Object? _addressError;
  late final List<int> _cartItemIds;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.orderRepository ??
        widget.orderController?.repository ??
        DioOrderRepository(AuthHttpClient(sessionController: widget.sessionController));
    _effectiveOrderController =
        widget.orderController ??
        OrderController(
          repository: _repository,
          sessionController: widget.sessionController,
        );
    _addressRepository =
        widget.addressRepository ??
        DioAddressRepository(AuthHttpClient(sessionController: widget.sessionController));
    _ownsCheckout = widget.checkoutController == null;
    _checkout =
        widget.checkoutController ??
        CheckoutController(
          repository: _repository,
          sessionController: widget.sessionController,
          cartController: widget.cartController,
          orderController: _effectiveOrderController,
        );
    _cartItemIds = widget.cartController.items
        .where(
          (item) =>
              item.available && widget.cartController.selectedIds.contains(item.id),
        )
        .map((item) => item.id)
        .toList(growable: false);
    unawaited(_loadAddresses());
  }

  @override
  void dispose() {
    if (_ownsCheckout) {
      _checkout.dispose();
    }
    super.dispose();
  }

  Future<void> _loadAddresses() async {
    setState(() {
      _loadingAddresses = true;
      _addressError = null;
    });
    try {
      final addresses = await _addressRepository.fetchAddresses();
      if (!mounted) return;
      Address? chosen;
      for (final address in addresses) {
        if (address.isDefault) {
          chosen = address;
          break;
        }
      }
      chosen ??= addresses.isEmpty ? null : addresses.first;
      setState(() {
        _selectedAddress = chosen;
        _loadingAddresses = false;
        _addressError = null;
      });
      await _runPreview();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingAddresses = false;
        _addressError = error;
      });
    }
  }

  Future<void> _runPreview() async {
    final address = _selectedAddress;
    if (address == null || _cartItemIds.isEmpty) {
      _checkout.reset();
      return;
    }
    await _checkout.loadPreview(addressId: address.id, cartItemIds: _cartItemIds);
    if (mounted) setState(() {});
  }

  Future<void> _selectAddress() async {
    final result = await Navigator.of(context).push<Address>(
      MaterialPageRoute(
        builder: (_) => AddressPage(
          repository: _addressRepository,
          selectionMode: true,
          selectedAddressId: _selectedAddress?.id,
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() => _selectedAddress = result);
    await _runPreview();
  }

  Future<void> _addAddress() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddressEditPage(repository: _addressRepository),
      ),
    );
    if (saved == true && mounted) {
      await _loadAddresses();
    }
  }

  Future<void> _submit() async {
    if (_checkout.submitting.value) return;
    final ok = await _checkout.submit();
    if (!mounted) return;
    if (ok && _checkout.createdOrder.value != null) {
      final order = _checkout.createdOrder.value!;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderSuccessPage(
            order: order,
            orderController: _effectiveOrderController,
            cartController: widget.cartController,
            sessionController: widget.sessionController,
          ),
        ),
      );
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('确认订单')),
      body: SafeArea(
        child: Obx(() => _buildBody(context)),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final loadingPreview = _checkout.loadingPreview.value;
    final submitting = _checkout.submitting.value;
    final preview = _checkout.preview.value;
    final error = _checkout.errorMessage.value;
    return SingleChildScrollView(
      key: const Key('checkout-scroll'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const Key('checkout-demo-notice'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text('教学演示 · 模拟交易，不会产生真实扣款'),
          ),
          const SizedBox(height: 12),
          _buildAddressCard(context, theme),
          const SizedBox(height: 12),
          if (_cartItemIds.isEmpty)
            const Padding(
              key: Key('checkout-empty'),
              padding: EdgeInsets.all(24),
              child: Text('请先在购物车选择要结算的商品'),
            )
          else if (_loadingAddresses)
            const Center(child: CircularProgressIndicator(key: Key('checkout-address-loading')))
          else if (loadingPreview)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(key: Key('checkout-preview-loading'))),
            )
          else if (preview == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        error,
                        key: const Key('checkout-error'),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  OutlinedButton(
                    key: const Key('checkout-repreview'),
                    onPressed: _selectedAddress == null ? null : _runPreview,
                    child: const Text('重新确认订单'),
                  ),
                ],
              ),
            )
          else ...[
            Text(
              '商品清单',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            for (final item in preview.items) _buildItemCard(theme, item),
            const SizedBox(height: 12),
            _buildAmountCard(context, theme, preview, submitting, error),
          ],
        ],
      ),
    );
  }

  Widget _buildAddressCard(BuildContext context, ThemeData theme) {
    if (_addressError != null) {
      return Container(
        key: const Key('checkout-address-error'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.colorScheme.errorContainer),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _addressError is ApiException
                    ? (_addressError as ApiException).message
                    : '地址加载失败',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
            TextButton(
              key: const Key('checkout-address-retry'),
              onPressed: _loadAddresses,
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }
    if (_selectedAddress == null) {
      return Container(
        key: const Key('checkout-no-address'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x14000000)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('收货地址', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            const Text('暂无收货地址，请先新增地址后再提交订单'),
            const SizedBox(height: 8),
            FilledButton.tonal(
              key: const Key('checkout-add-address'),
              onPressed: _loadingAddresses ? null : _addAddress,
              child: const Text('新增地址'),
            ),
          ],
        ),
      );
    }
    final address = _selectedAddress!;
    return Container(
      key: const Key('checkout-address'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x14000000)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('收货地址', style: theme.textTheme.titleMedium),
              const Spacer(),
              TextButton(
                key: const Key('checkout-select-address'),
                onPressed: _selectAddress,
                child: const Text('重新选择地址'),
              ),
            ],
          ),
          Text(
            '${address.recipient}  ${address.phone}',
            key: const Key('checkout-address-contact'),
            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(address.fullAddress, key: const Key('checkout-address-full')),
        ],
      ),
    );
  }

  Widget _buildItemCard(ThemeData theme, OrderPreviewItem item) {
    final imageUrl = resolveResourceUrl(item.coverUrl);
    return Container(
      key: Key('checkout-item-${item.cartItemId}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x14000000)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 52,
              height: 52,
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
                Text(
                  '${item.specName} × ${item.quantity}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text('单价 ${formatPrice(item.unitPriceCent)}'),
              ],
            ),
          ),
          Text(
            formatPrice(item.subtotalCent),
            key: Key('checkout-item-subtotal-${item.cartItemId}'),
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountCard(
    BuildContext context,
    ThemeData theme,
    OrderPreview preview,
    bool submitting,
    String? error,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _amountRow('商品总金额', formatPrice(preview.goodsAmountCent), const Key('checkout-goods-amount')),
              _amountRow('运费', formatPrice(preview.shippingFeeCent), const Key('checkout-shipping-fee')),
              const Divider(),
              _amountRow(
                '应付金额',
                formatPrice(preview.payableAmountCent),
                const Key('checkout-payable'),
                emphasize: true,
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              error,
              key: const Key('checkout-error'),
              style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w500),
            ),
          ),
        const SizedBox(height: 14),
        FilledButton(
          key: const Key('checkout-submit'),
          onPressed: submitting || _selectedAddress == null ? null : _submit,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('提交订单'),
          ),
        ),
      ],
    );
  }

  Widget _amountRow(String label, String value, Key key, {bool emphasize = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label),
          const Spacer(),
          Text(
            value,
            key: key,
            style: emphasize
                ? TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
