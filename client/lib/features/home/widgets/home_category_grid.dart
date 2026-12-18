// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../models/category_item.dart';

class HomeCategoryGrid extends StatelessWidget {
  const HomeCategoryGrid({
    super.key,
    required this.categories,
    required this.onCategoryTap,
  });

  final List<CategoryItem> categories;
  final ValueChanged<CategoryItem> onCategoryTap;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final gridWidth = constraints.maxWidth > 760
            ? 760.0
            : constraints.maxWidth;
        final columns = constraints.maxWidth < 360 || textScale > 1.3 ? 3 : 6;
        final cellHeight = 52.0 + 8.0 + 28.0 * textScale;
        return Center(
          child: SizedBox(
            width: gridWidth,
            child: GridView.builder(
              key: const Key('home-categories-grid'),
              shrinkWrap: true,
              primary: false,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              itemCount: categories.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisExtent: cellHeight,
                mainAxisSpacing: 4,
                crossAxisSpacing: 8,
              ),
              itemBuilder: (context, index) {
                final category = categories[index];
                return _CategoryEntry(
                  category: category,
                  onTap: () => onCategoryTap(category),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _CategoryEntry extends StatelessWidget {
  const _CategoryEntry({required this.category, required this.onTap});

  final CategoryItem category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      key: Key('category-item-${category.id}'),
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.center,
              child: _CategoryIcon(category: category),
            ),
            const SizedBox(height: 8),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({required this.category});

  final CategoryItem category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final url = resolveResourceUrl(category.iconUrl);
    if (url.isEmpty) {
      return _placeholder(theme);
    }
    return Image.network(
      url,
      key: Key('category-icon-${category.id}'),
      fit: BoxFit.contain,
      width: 40,
      height: 40,
      errorBuilder: (context, error, stackTrace) => _placeholder(theme),
    );
  }

  Widget _placeholder(ThemeData theme) {
    return Container(
      key: Key('category-icon-placeholder-${category.id}'),
      width: 44,
      height: 44,
      alignment: Alignment.center,
      child: Icon(
        Icons.category_outlined,
        size: 26,
        color: theme.colorScheme.onPrimaryContainer,
      ),
    );
  }
}
