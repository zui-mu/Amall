// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class CartTabIcon extends StatelessWidget {
  const CartTabIcon({
    super.key,
    required this.selected,
    this.itemCount,
    this.color,
  });

  final bool selected;
  final int? itemCount;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      selected ? Icons.shopping_bag : Icons.shopping_bag_outlined,
      color: color,
    );
    final count = itemCount;
    if (count == null || count <= 0) {
      return icon;
    }
    final label = count > 99 ? '99+' : '$count';
    return Badge(
      key: const Key('cart-count-badge'),
      label: Text(label),
      child: icon,
    );
  }
}
