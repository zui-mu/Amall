import '../../core/api_exception.dart';

class CartItem {
  const CartItem({
    required this.id,
    required this.skuId,
    required this.productId,
    required this.productName,
    required this.specName,
    required this.coverUrl,
    required this.priceCent,
    required this.stock,
    required this.quantity,
    required this.subtotalCent,
    required this.available,
    required this.productStatus,
    required this.skuStatus,
  });

  factory CartItem.fromJson(dynamic json) {
    if (json is! Map) {
      throw ApiException.parsing('购物车条目必须是对象');
    }
    final map = Map<String, dynamic>.from(json);
    return CartItem(
      id: _readInt(map, 'id'),
      skuId: _readInt(map, 'skuId'),
      productId: _readInt(map, 'productId'),
      productName: _readString(map, 'productName'),
      specName: _readString(map, 'specName'),
      coverUrl: _readOptionalString(map, 'coverUrl'),
      priceCent: _readInt(map, 'priceCent'),
      stock: _readInt(map, 'stock'),
      quantity: _readInt(map, 'quantity'),
      subtotalCent: _readInt(map, 'subtotalCent'),
      available: _readBool(map, 'available'),
      productStatus: _readString(map, 'productStatus'),
      skuStatus: _readString(map, 'skuStatus'),
    );
  }

  final int id;
  final int skuId;
  final int productId;
  final String productName;
  final String specName;
  final String coverUrl;
  final int priceCent;
  final int stock;
  final int quantity;
  final int subtotalCent;
  final bool available;
  final String productStatus;
  final String skuStatus;

  bool get soldOut => stock <= 0;
  bool get offShelf => productStatus != 'ON_SALE' || skuStatus != 'ON_SALE';
  String get unavailableLabel => soldOut ? '已售罄' : '商品已下架';
}

class CartView {
  const CartView({
    required this.items,
    required this.totalQuantity,
    required this.totalAmountCent,
  });

  factory CartView.fromJson(dynamic json) {
    if (json is! Map) {
      throw ApiException.parsing('购物车数据必须是对象');
    }
    final map = Map<String, dynamic>.from(json);
    final rawItems = map['items'];
    if (rawItems is! List) {
      throw ApiException.parsing('购物车 items 必须是数组');
    }
    return CartView(
      items: List<CartItem>.unmodifiable(rawItems.map(CartItem.fromJson)),
      totalQuantity: _readInt(map, 'totalQuantity'),
      totalAmountCent: _readInt(map, 'totalAmountCent'),
    );
  }

  final List<CartItem> items;
  final int totalQuantity;
  final int totalAmountCent;
}

int _readInt(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is int) return value;
  throw ApiException.parsing('字段 $field 必须是整数');
}

String _readString(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is String) return value;
  throw ApiException.parsing('字段 $field 必须是字符串');
}

String _readOptionalString(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value == null) return '';
  if (value is String) return value.trim();
  throw ApiException.parsing('字段 $field 必须是字符串');
}

bool _readBool(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is bool) return value;
  throw ApiException.parsing('字段 $field 必须是布尔值');
}
