// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../catalog/product.dart';
import '../../../shared/product_card.dart';
import '../models/home_section.dart';

class HomeSectionBlock extends StatelessWidget {
  const HomeSectionBlock({
    super.key,
    required this.section,
    required this.onProductTap,
    required this.onViewAll,
  });

  final HomeSection section;
  final ValueChanged<Product> onProductTap;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    const cardWidth = 152.0;
    final cardHeight =
        cardWidth + 96.0 + (textScale - 1.0).clamp(0.0, 2.0) * 88.0;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Flex(
              direction: Axis.horizontal,
              children: [
                Expanded(
                  child: Text(
                    section.name,
                    key: Key('section-title-${section.code}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  key: Key('section-view-all-${section.code}'),
                  onPressed: onViewAll,
                  child: const Text('查看全部'),
                ),
              ],
            ),
          ),
          if (section.products.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Text(
                '该专题暂无商品',
                key: Key('section-empty-${section.code}'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            SizedBox(
              height: cardHeight,
              child: ListView.separated(
                key: Key('section-list-${section.code}'),
                scrollDirection: Axis.horizontal,
                primary: false,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: section.products.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final product = section.products[index];
                  return SizedBox(
                    width: cardWidth,
                    child: ProductCard(
                      key: Key('section-${section.code}-product-${product.id}'),
                      product: product,
                      onTap: () => onProductTap(product),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
