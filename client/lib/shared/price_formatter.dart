String formatPrice(int cents, [String symbol = '¥']) {
  final negative = cents < 0;
  final absolute = cents.abs();
  final whole = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  final sign = negative ? '-' : '';
  return '$sign$symbol$whole.$fraction';
}

int? parseYuanToCents(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(trimmed)) return null;
  final parts = trimmed.split('.');
  final yuan = int.parse(parts[0]);
  final fractionText = parts.length > 1
      ? parts[1].padRight(2, '0')
      : '00';
  final cents = int.parse(fractionText);
  return yuan * 100 + cents;
}
