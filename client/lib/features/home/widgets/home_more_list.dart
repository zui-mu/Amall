// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/api_exception.dart';
import '../../../shared/product_card.dart';
import '../../catalog/product.dart';
import '../home_controller.dart';
import 'home_module_feedback.dart';

class HomeMoreList extends StatelessWidget {
  const HomeMoreList({
    super.key,
    required this.state,
    required this.onProductTap,
    required this.onRetryInitial,
    required this.onLoadNext,
  });

  final HomeRecommendationState state;
  final ValueChanged<Product> onProductTap;
  final VoidCallback onRetryInitial;
  final VoidCallback onLoadNext;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(slivers: _buildSlivers(context));
  }

  List<Widget> _buildSlivers(BuildContext context) {
    if (!state.hasLoadedOnce) {
      if (state.hasInitialError) {
        return [
          SliverToBoxAdapter(
            child: HomeModuleFeedback(
              key: const Key('recommendations-error'),
              icon: Icons.error_outline_rounded,
              message: _errorMessage(state.error),
              onRetry: onRetryInitial,
              retryKey: const Key('recommendations-retry'),
            ),
          ),
        ];
      }
      return const [
        SliverToBoxAdapter(
          child: HomeModuleFeedback(
            key: Key('recommendations-loading'),
            loading: true,
          ),
        ),
      ];
    }

    final items = state.items;
    if (items.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: HomeModuleFeedback(
            key: Key('recommendations-empty'),
            icon: Icons.storefront_outlined,
            message: '暂无推荐商品',
          ),
        ),
      ];
    }

    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
          child: Flex(
            direction: Axis.horizontal,
            children: [
              Expanded(
                child: Text(
                  '猜你喜欢',
                  key: const Key('home-recommend-title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '共 ${state.total} 件商品',
                key: const Key('home-recommend-total'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
      SliverLayoutBuilder(
        builder: (context, constraints) {
          const horizontalPadding = 32.0;
          const spacing = 12.0;
          const maxCardWidth = 240.0;
          const minCardWidth = 140.0;
          final available = constraints.crossAxisExtent > horizontalPadding
              ? constraints.crossAxisExtent - horizontalPadding
              : 1.0;
          final maxByWidth = (available / minCardWidth).floor();
          final upperBound = maxByWidth < 1 ? 1 : maxByWidth;
          final crossAxisCount = (available / maxCardWidth)
              .ceil()
              .clamp(1, upperBound)
              .toInt();
          final cardWidth =
              (available - spacing * (crossAxisCount - 1)) / crossAxisCount;
          final extraInfoHeight = (textScale - 1.0).clamp(0.0, 2.0) * 88.0;
          final mainAxisExtent = cardWidth + 96 + extraInfoHeight;
          return SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            sliver: SliverGrid(
              key: const Key('home-recommend-grid'),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisExtent: mainAxisExtent,
                mainAxisSpacing: spacing,
                crossAxisSpacing: spacing,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
                final product = items[index];
                return ProductCard(
                  key: ValueKey('product-card-${product.id}'),
                  product: product,
                  onTap: () => onProductTap(product),
                );
              }, childCount: items.length),
            ),
          );
        },
      ),
      SliverToBoxAdapter(child: _buildFooter(context)),
    ];
  }

  Widget _buildFooter(BuildContext context) {
    final theme = Theme.of(context);
    if (state.isRefreshing) {
      return const SizedBox(height: 8);
    }
    if (state.isLoading) {
      return Padding(
        key: const Key('home-more-loading'),
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Text(
              '正在加载',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    if (state.hasPaginationError) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: TextButton(
            key: const Key('home-more-retry'),
            onPressed: onLoadNext,
            child: const Text('加载失败，点击重试'),
          ),
        ),
      );
    }
    if (!state.hasMore) {
      return Padding(
        key: const Key('home-more-end'),
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            '已经到底了',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    return const SizedBox(height: 12);
  }

  String _errorMessage(Object? error) {
    if (error is ApiException) {
      return '推荐商品加载失败：${error.message}';
    }
    return '推荐商品加载失败';
  }
}
