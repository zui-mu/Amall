// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/api_exception.dart';
import '../../../shared/price_formatter.dart';
import '../../../shared/product_card.dart';
import '../product.dart';
import '../product_browse_controller.dart';
import '../product_repository.dart';

class BrowseProductView extends StatelessWidget {
  const BrowseProductView({
    super.key,
    required this.prefix,
    required this.state,
    required this.onProductTap,
    required this.onRetryInitial,
    required this.onLoadNext,
    required this.onRetryPagination,
    required this.emptyMessage,
    this.filter,
    this.onFilterChanged,
  });

  static const double _loadMoreThreshold = 280;

  final String prefix;
  final ProductBrowseState state;
  final ValueChanged<Product> onProductTap;
  final VoidCallback onRetryInitial;
  final VoidCallback onLoadNext;
  final VoidCallback onRetryPagination;
  final String emptyMessage;
  final ProductFilter? filter;
  final ValueChanged<ProductFilter>? onFilterChanged;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      key: Key('$prefix-products'),
      onNotification: (notification) {
        if (notification.metrics.axis != Axis.vertical) {
          return false;
        }
        if (notification.metrics.extentAfter <= _loadMoreThreshold &&
            state.hasLoadedOnce &&
            state.hasMore &&
            !state.isLoading &&
            !state.hasPaginationError) {
          onLoadNext();
        }
        return false;
      },
      child: CustomScrollView(
        key: Key('$prefix-scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: _buildSlivers(context),
      ),
    );
  }

  List<Widget> _buildSlivers(BuildContext context) {
    if (!state.hasLoadedOnce) {
      if (state.hasInitialError) {
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: _BrowseMessage(
              key: Key('$prefix-error'),
              icon: Icons.error_outline_rounded,
              title: '商品加载失败',
              detail: _errorMessage(state.error),
              actionKey: Key('$prefix-retry'),
              actionLabel: '重试',
              onAction: onRetryInitial,
            ),
          ),
        ];
      }
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(key: Key('$prefix-loading')),
          ),
        ),
      ];
    }

    final filterBar = (filter != null && onFilterChanged != null)
        ? <Widget>[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: _ProductFilterBar(
                  prefix: prefix,
                  filter: filter!,
                  onChanged: onFilterChanged!,
                ),
              ),
            ),
          ]
        : const <Widget>[];

    if (state.items.isEmpty) {
      return [
        ...filterBar,
        SliverFillRemaining(
          hasScrollBody: false,
          child: _BrowseMessage(
            key: Key('$prefix-empty'),
            icon: Icons.inventory_2_outlined,
            title: emptyMessage,
            detail: '换一换看看其他商品吧',
          ),
        ),
      ];
    }

    return [
      ...filterBar,
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            '共 ${state.total} 件商品',
            key: Key('$prefix-total'),
            style: Theme.of(context).textTheme.titleSmall,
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
          final textScale = MediaQuery.textScalerOf(context).scale(1.0);
          final extraInfoHeight = (textScale - 1.0).clamp(0.0, 2.0) * 88.0;
          final mainAxisExtent = cardWidth + 96 + extraInfoHeight;
          return SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            sliver: SliverGrid(
              key: Key('$prefix-grid'),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisExtent: mainAxisExtent,
                mainAxisSpacing: spacing,
                crossAxisSpacing: spacing,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
                final product = state.items[index];
                return ProductCard(
                  key: Key('$prefix-product-${product.id}'),
                  product: product,
                  onTap: () => onProductTap(product),
                );
              }, childCount: state.items.length),
            ),
          );
        },
      ),
      SliverToBoxAdapter(child: _buildFooter(context)),
    ];
  }

  Widget _buildFooter(BuildContext context) {
    final theme = Theme.of(context);
    if (state.isLoading) {
      return Padding(
        key: Key('$prefix-pagination-loading'),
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
            key: Key('$prefix-pagination-retry'),
            onPressed: onRetryPagination,
            child: const Text('加载失败，点击重试'),
          ),
        ),
      );
    }
    if (!state.hasMore) {
      return Padding(
        key: Key('$prefix-pagination-end'),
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
      return error.message;
    }
    return '请检查网络后重试';
  }
}

class _ProductFilterBar extends StatefulWidget {
  const _ProductFilterBar({
    required this.prefix,
    required this.filter,
    required this.onChanged,
  });

  final String prefix;
  final ProductFilter filter;
  final ValueChanged<ProductFilter> onChanged;

  @override
  State<_ProductFilterBar> createState() => _ProductFilterBarState();
}

class _ProductFilterBarState extends State<_ProductFilterBar> {
  late final TextEditingController _minController;
  late final TextEditingController _maxController;
  String _sort = '';

  @override
  void initState() {
    super.initState();
    _minController = TextEditingController();
    _maxController = TextEditingController();
    _syncFromFilter();
  }

  @override
  void didUpdateWidget(covariant _ProductFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filter != widget.filter) {
      _syncFromFilter();
    }
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  void _syncFromFilter() {
    _sort = widget.filter.sort ?? '';
    _minController.text = _formatInput(widget.filter.minPriceCent);
    _maxController.text = _formatInput(widget.filter.maxPriceCent);
  }

  static String _formatInput(int? cents) {
    if (cents == null) return '';
    if (cents % 100 == 0) return '${cents ~/ 100}';
    return (cents / 100).toStringAsFixed(2);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _apply({String? sortOverride}) {
    final minText = _minController.text.trim();
    final maxText = _maxController.text.trim();
    final minCents = parseYuanToCents(minText);
    final maxCents = parseYuanToCents(maxText);
    if (minText.isNotEmpty && minCents == null) {
      _showError('最低价格式不正确');
      return;
    }
    if (maxText.isNotEmpty && maxCents == null) {
      _showError('最高价格式不正确');
      return;
    }
    if (minCents != null && maxCents != null && minCents > maxCents) {
      _showError('最低价不能大于最高价');
      return;
    }
    final nextSort = sortOverride ?? _sort;
    setState(() {
      _sort = nextSort;
    });
    widget.onChanged(
      ProductFilter(
        query: widget.filter.query,
        categoryId: widget.filter.categoryId,
        section: widget.filter.section,
        sort: nextSort.isEmpty ? null : nextSort,
        minPriceCent: minCents,
        maxPriceCent: maxCents,
      ),
    );
  }

  void _clear() {
    _minController.clear();
    _maxController.clear();
    setState(() => _sort = '');
    widget.onChanged(
      ProductFilter(
        query: widget.filter.query,
        categoryId: widget.filter.categoryId,
        section: widget.filter.section,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prefix = widget.prefix;
    return Container(
      key: Key('$prefix-filter-bar'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DropdownButton<String>(
            key: Key('$prefix-filter-sort'),
            value: _sort,
            isDense: true,
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: '', child: Text('默认排序')),
              DropdownMenuItem(value: 'price_asc', child: Text('价格升序')),
              DropdownMenuItem(value: 'price_desc', child: Text('价格降序')),
            ],
            onChanged: (value) => _apply(sortOverride: value ?? ''),
          ),
          SizedBox(
            width: 96,
            child: TextField(
              key: Key('$prefix-filter-min-price'),
              controller: _minController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                hintText: '最低价(元)',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          SizedBox(
            width: 96,
            child: TextField(
              key: Key('$prefix-filter-max-price'),
              controller: _maxController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                hintText: '最高价(元)',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          FilledButton.tonal(
            key: Key('$prefix-filter-apply'),
            onPressed: _apply,
            child: const Text('筛选'),
          ),
          TextButton(
            key: Key('$prefix-filter-clear'),
            onPressed: _clear,
            child: const Text('清除'),
          ),
        ],
      ),
    );
  }
}

class _BrowseMessage extends StatelessWidget {
  const _BrowseMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    this.actionKey,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Key? actionKey;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            if (onAction != null && actionLabel != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                key: actionKey,
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
