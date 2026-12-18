import 'package:get/get.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/price_formatter.dart';
import '../auth/session_controller.dart';
import 'cart_controller.dart';
import 'cart_models.dart';

class CartPage extends StatefulWidget {
  const CartPage({
    super.key,
    required this.onBrowse,
    this.cartController,
    this.sessionController,
    this.onCheckout,
  });

  final VoidCallback onBrowse;
  final CartController? cartController;
  final SessionController? sessionController;
  final VoidCallback? onCheckout;

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  late final CartController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.cartController == null;
    _controller = widget.cartController ?? CartController.guest();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = List<CartItem>.of(_controller.items);
      final selectedIdsSnapshot = _controller.selectedIds.toSet();
      final updatingId = _controller.updatingItemId.value;
      if (_controller.isLoading.value && items.isEmpty) {
        return const Center(
          child: CircularProgressIndicator(key: Key('cart-loading')),
        );
      }
      if (items.isEmpty) {
        return _EmptyCart(onBrowse: widget.onBrowse);
      }
      return Column(
        children: [
          if (_controller.errorMessage.value != null)
            Container(
              key: const Key('cart-error'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Theme.of(context).colorScheme.errorContainer,
              child: Text(
                _controller.errorMessage.value!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          Expanded(
            child: ListView.separated(
              key: const Key('cart-list'),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                return _CartItemCard(
                  controller: _controller,
                  item: item,
                  selected: selectedIdsSnapshot.contains(item.id),
                  updating: updatingId == item.id,
                );
              },
            ),
          ),
          _CartSummary(controller: _controller, onCheckout: widget.onCheckout),
        ],
      );
    });
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.shopping_bag_outlined,
                size: 42,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '购物车还是空的',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '去首页挑选喜欢的商品吧',
              key: const Key('cart-empty-hint'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('cart-browse'),
              onPressed: onBrowse,
              child: const Text('去逛逛'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.controller,
    required this.item,
    required this.selected,
    required this.updating,
  });

  final CartController controller;
  final CartItem item;
  final bool selected;
  final bool updating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final imageUrl = resolveResourceUrl(item.coverUrl);
    return Container(
      key: Key('cart-item-${item.id}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected
              ? theme.colorScheme.primary.withValues(alpha: 0.5)
              : const Color(0x14000000),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            key: Key('cart-select-${item.id}'),
            value: selected && item.available,
            onChanged: item.available
                ? (value) => controller.toggleSelected(item.id, value ?? false)
                : null,
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 72,
              height: 72,
              child: imageUrl.isEmpty
                  ? Container(
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.image_not_supported_outlined),
                    )
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.image_not_supported_outlined),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.productName,
                        key: Key('cart-name-${item.id}'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      key: Key('cart-delete-${item.id}'),
                      tooltip: '删除',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: updating
                          ? null
                          : () => controller.deleteItem(item.id),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.specName,
                  key: Key('cart-spec-${item.id}'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (!item.available) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.unavailableLabel,
                    key: Key('cart-unavailable-${item.id}'),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      formatPrice(item.priceCent),
                      key: Key('cart-price-${item.id}'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      key: Key('cart-qty-decrease-${item.id}'),
                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                      onPressed: item.available && item.quantity > 1 && !updating
                          ? () => controller.updateQuantity(
                              item.id,
                              item.quantity - 1,
                            )
                          : null,
                    ),
                    Text(
                      '${item.quantity}',
                      key: Key('cart-qty-${item.id}'),
                      style: theme.textTheme.bodyMedium,
                    ),
                    IconButton(
                      key: Key('cart-qty-increase-${item.id}'),
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                      onPressed:
                          item.available &&
                              item.quantity < item.stock &&
                              !updating
                          ? () => controller.updateQuantity(
                              item.id,
                              item.quantity + 1,
                            )
                          : null,
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '小计 ${formatPrice(item.subtotalCent)}',
                    key: Key('cart-subtotal-${item.id}'),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartSummary extends StatelessWidget {
  const _CartSummary({required this.controller, this.onCheckout});

  final CartController controller;
  final VoidCallback? onCheckout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Container(
        key: const Key('cart-summary'),
        padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: const Border(top: BorderSide(color: Color(0x14000000))),
        ),
        child: Row(
          children: [
            Checkbox(
              key: const Key('cart-select-all'),
              value: controller.allSelected,
              onChanged: controller.availableItems.isEmpty
                  ? null
                  : (value) => controller.setAllSelected(value ?? false),
            ),
            const Text('全选'),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '已选 ${controller.selectedQuantity} 件',
                  key: const Key('cart-selected-count'),
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  '合计 ${formatPrice(controller.selectedAmountCent)}',
                  key: const Key('cart-total'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            FilledButton(
              key: const Key('cart-checkout'),
              onPressed: controller.selectedQuantity > 0 ? onCheckout : null,
              child: const Text('结算'),
            ),
          ],
        ),
      ),
    );
  }
}
