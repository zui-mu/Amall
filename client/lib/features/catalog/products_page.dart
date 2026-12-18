// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/api_exception.dart';
import '../../core/page_result.dart';
import '../../shared/product_card.dart';
import 'product.dart';
import 'product_repository.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key, this.repository, this.embedded = false});

  final ProductRepository? repository;
  final bool embedded;

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  static const int _pageSize = 10;
  static const String _section = 'recommend';

  late final ProductRepository _repository;
  PageResult<Product>? _result;
  Object? _error;
  bool _loading = true;
  int _requestGeneration = 0;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? DioProductRepository(DioApiClient());
    _fetch();
  }

  Future<void> _fetch() async {
    final generation = ++_requestGeneration;
    try {
      final result = await _repository.fetchPage(
        page: 1,
        size: _pageSize,
        section: _section,
      );
      if (!mounted || generation != _requestGeneration) {
        return;
      }
      setState(() {
        _result = result;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _requestGeneration) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _retry() async {
    if (_loading) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    await _fetch();
  }

  @override
  Widget build(BuildContext context) {
    final content = _buildBody(context);
    if (widget.embedded) {
      return content;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('拾光优选'), centerTitle: true),
      body: SafeArea(child: content),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(key: Key('products-loading')),
      );
    }
    final error = _error;
    if (error != null) {
      return _MessageView(
        title: '商品加载失败',
        detail: _errorMessage(error),
        onRetry: _retry,
      );
    }
    final result = _result;
    if (result == null || result.items.isEmpty) {
      return _MessageView(title: '暂无商品', detail: '稍后再来看看吧', onRetry: _retry);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        const horizontalPadding = 32.0;
        const spacing = 12.0;
        const maxCardWidth = 240.0;
        const minCardWidth = 140.0;
        final available = constraints.maxWidth > horizontalPadding
            ? constraints.maxWidth - horizontalPadding
            : 1.0;
        final maxByWidth = (available / minCardWidth).floor();
        final upperBound = maxByWidth < 1 ? 1 : maxByWidth;
        final crossAxisCount = (available / maxCardWidth)
            .ceil()
            .clamp(1, upperBound)
            .toInt();
        final cardWidth =
            (available - spacing * (crossAxisCount - 1)) / crossAxisCount;
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final extraInfoHeight = (textScale - 1.0).clamp(0.0, 2.0) * 88.0;
        final mainAxisExtent = cardWidth + 88 + extraInfoHeight;
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    Text(
                      '共 ${result.total} 件商品',
                      key: const Key('products-total'),
                      style: theme.textTheme.titleSmall,
                    ),
                    const Spacer(),
                    if (result.hasMore)
                      Text(
                        '还有更多',
                        key: const Key('products-has-more'),
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisExtent: mainAxisExtent,
                  mainAxisSpacing: spacing,
                  crossAxisSpacing: spacing,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final product = result.items[index];
                  return ProductCard(
                    key: ValueKey('product-card-${product.id}'),
                    product: product,
                  );
                }, childCount: result.items.length),
              ),
            ),
          ],
        );
      },
    );
  }

  String _errorMessage(Object error) {
    if (error is ApiException) {
      return error.message;
    }
    return '请检查网络后重试';
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.title,
    required this.detail,
    required this.onRetry,
  });

  final String title;
  final String detail;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.storefront_outlined,
              size: 48,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              key: const Key('products-retry'),
              onPressed: onRetry,
              child: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }
}
