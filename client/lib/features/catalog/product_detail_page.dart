import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/api_client.dart';
import '../../core/api_exception.dart';
import '../../shared/price_formatter.dart';
import '../auth/session_controller.dart';
import '../cart/cart_controller.dart';
import 'product.dart';
import 'product_repository.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.productId,
    this.repository,
    this.cartController,
    this.sessionController,
  });

  final int productId;
  final ProductRepository? repository;
  final CartController? cartController;
  final SessionController? sessionController;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late final ProductRepository _repository;
  final PageController _pageController = PageController();
  ProductDetail? _detail;
  Object? _error;
  bool _loading = true;
  int _imageIndex = 0;
  int _generation = 0;
  int? _selectedSkuId;
  int _quantity = 1;
  bool _addingToCart = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? DioProductRepository(DioApiClient());
    unawaited(_load());
  }

  @override
  void dispose() {
    _generation++;
    _pageController.dispose();
    super.dispose();
  }

  ProductSku? get _selectedSku {
    final detail = _detail;
    final selectedId = _selectedSkuId;
    if (detail == null || selectedId == null) return null;
    for (final sku in detail.skus) {
      if (sku.id == selectedId) return sku;
    }
    return null;
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await _repository.fetchDetail(widget.productId);
      if (!mounted || generation != _generation) {
        return;
      }
      int? initialSku;
      for (final sku in detail.skus) {
        if (sku.inStock && sku.stock > 0) {
          initialSku = sku.id;
          break;
        }
      }
      setState(() {
        _detail = detail;
        _loading = false;
        _error = null;
        _imageIndex = 0;
        _selectedSkuId = initialSku;
        _quantity = 1;
      });
    } catch (error) {
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _detail = null;
        _loading = false;
        _error = error;
      });
    }
  }

  String _errorTitle(Object? error) {
    if (error is ApiException) {
      if (error.code == 'PRODUCT_OFF_SHELF') return '商品已下架';
      if (error.code == 'PRODUCT_UNAVAILABLE') return '商品暂不可售';
      if (error.code == 'NOT_FOUND' || error.statusCode == 404) return '商品不存在';
    }
    return '商品详情加载失败';
  }

  void _selectSku(ProductSku sku) {
    if (!sku.inStock || sku.stock <= 0) return;
    setState(() {
      _selectedSkuId = sku.id;
      if (_quantity < 1) _quantity = 1;
      if (_quantity > sku.stock) _quantity = sku.stock;
    });
  }

  void _changeQuantity(int delta) {
    final sku = _selectedSku;
    if (sku == null || !sku.inStock || sku.stock <= 0) return;
    final next = (_quantity + delta).clamp(1, sku.stock).toInt();
    if (next == _quantity) return;
    setState(() => _quantity = next);
  }

  Future<void> _handleAddToCart(ProductSku sku) async {
    if (_addingToCart || !sku.inStock || sku.stock <= 0) return;
    final session = widget.sessionController;
    if (session == null || !session.isAuthenticated) {
      final result = await Navigator.of(context).pushNamed(AppRoutes.login);
      if (!mounted) return;
      if (result == true) {
        _showMessage('登录成功，请确认规格和数量后加入购物车');
      }
      return;
    }
    final cart = widget.cartController;
    if (cart == null) {
      _showMessage('购物车暂不可用');
      return;
    }
    setState(() => _addingToCart = true);
    final ok = await cart.addItem(skuId: sku.id, quantity: _quantity);
    if (!mounted) return;
    setState(() => _addingToCart = false);
    if (ok) {
      _showMessage('已加入购物车：${sku.specName} × $_quantity');
    } else {
      _showMessage(cart.errorMessage.value ?? '加入购物车失败');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('商品详情')),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(key: Key('detail-loading')),
      );
    }
    final error = _error;
    if (error != null) {
      return Center(
        key: const Key('detail-error'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 48,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(
                _errorTitle(error),
                key: const Key('detail-error-title'),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                error is ApiException ? error.message : '请检查网络后重试',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                key: const Key('detail-retry'),
                onPressed: _load,
                child: const Text('重试'),
              ),
            ],
          ),
        ),
      );
    }
    final detail = _detail;
    if (detail == null) {
      return const SizedBox.shrink();
    }
    final selectedSku = _selectedSku;
    final selectedAvailable =
        selectedSku != null && selectedSku.inStock && selectedSku.stock > 0;
    final displayPrice = selectedSku?.priceCent ?? detail.minPriceCent;
    final displayInStock = selectedSku == null ? detail.inStock : selectedAvailable;
    final images = detail.images.isEmpty ? const <String>[''] : detail.images;
    return SingleChildScrollView(
      key: const Key('detail-scroll'),
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 320,
            child: PageView.builder(
              key: const Key('detail-image-pageview'),
              controller: _pageController,
              itemCount: images.length,
              onPageChanged: (index) {
                if (mounted) setState(() => _imageIndex = index);
              },
              itemBuilder: (context, index) => _DetailImage(
                index: index,
                imageUrl: resolveResourceUrl(images[index]),
              ),
            ),
          ),
          if (images.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < images.length; index++)
                    Container(
                      key: Key(
                        index == _imageIndex
                            ? 'detail-image-indicator-selected-$index'
                            : 'detail-image-indicator-$index',
                      ),
                      width: index == _imageIndex ? 18 : 8,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: index == _imageIndex
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  detail.name,
                  key: const Key('detail-name'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        formatPrice(displayPrice),
                        key: const Key('detail-price'),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    KeyedSubtree(
                      key: const Key('detail-stock-status'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: displayInStock
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          displayInStock ? '有货' : '暂时缺货',
                          key: Key(
                            displayInStock
                                ? 'detail-in-stock'
                                : 'detail-out-of-stock',
                          ),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: displayInStock
                                ? theme.colorScheme.onPrimaryContainer
                                : theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      '分类',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      detail.categoryName,
                      key: const Key('detail-category'),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  selectedAvailable
                      ? '已选规格 ${selectedSku.specName}，库存 ${selectedSku.stock}'
                      : '请选择有货规格',
                  key: const Key('detail-selected-sku'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: selectedAvailable
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.error,
                  ),
                ),
                if (!detail.inStock) ...[
                  const SizedBox(height: 12),
                  Container(
                    key: const Key('detail-out-of-stock-notice'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '该商品暂时缺货',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  '商品描述',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  detail.description.isEmpty ? '暂无描述' : detail.description,
                  key: const Key('detail-description'),
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                const SizedBox(height: 16),
                Text(
                  '规格与价格',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  key: const Key('detail-sku-wrap'),
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final sku in detail.skus) _buildSkuChip(theme, sku),
                  ],
                ),
                if (selectedSku != null && selectedSku.inStock && selectedSku.stock > 0) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        '购买数量',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        key: const Key('detail-qty-decrease'),
                        tooltip: '减少',
                        onPressed: _quantity > 1
                            ? () => _changeQuantity(-1)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        '$_quantity',
                        key: const Key('detail-qty'),
                        style: theme.textTheme.titleMedium,
                      ),
                      IconButton(
                        key: const Key('detail-qty-increase'),
                        tooltip: '增加',
                        onPressed: _quantity < selectedSku.stock
                            ? () => _changeQuantity(1)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    key: const Key('detail-add-cart'),
                    onPressed: _addingToCart
                        ? null
                        : () => _handleAddToCart(selectedSku),                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: _addingToCart
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('加入购物车'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkuChip(ThemeData theme, ProductSku sku) {
    final available = sku.inStock && sku.stock > 0;
    final selected = sku.id == _selectedSkuId && available;
    return Material(
      key: Key('detail-sku-${sku.id}'),
      color: selected
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: available ? () => _selectSku(sku) : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                sku.specName,
                key: Key('detail-sku-name-${sku.id}'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: available ? null : theme.colorScheme.outline,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatPrice(sku.priceCent),
                    key: Key('detail-sku-price-${sku.id}'),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: available
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    available ? '库存 ${sku.stock}' : '缺货',
                    key: Key('detail-sku-stock-${sku.id}'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: available
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.error,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailImage extends StatelessWidget {
  const _DetailImage({required this.index, required this.imageUrl});

  final int index;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (imageUrl.isEmpty) return _placeholder(context);
    return Image.network(
      imageUrl,
      key: Key('detail-image-$index'),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: theme.colorScheme.surfaceContainerHighest,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => _placeholder(context),
    );
  }

  Widget _placeholder(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: Key('detail-image-placeholder-$index'),
      color: theme.colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_not_supported_outlined,
        size: 44,
        color: theme.colorScheme.outline,
      ),
    );
  }
}
