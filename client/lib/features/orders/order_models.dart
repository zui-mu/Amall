import '../../core/api_exception.dart';
import 'address.dart';

class OrderStatus {
  const OrderStatus._();

  static const String pendingPayment = 'PENDING_PAYMENT';
  static const String pendingReceipt = 'PENDING_RECEIPT';
  static const String completed = 'COMPLETED';
  static const String cancelled = 'CANCELLED';

  static const List<String> all = [
    pendingPayment,
    pendingReceipt,
    completed,
    cancelled,
  ];
}

String orderStatusLabel(String status) {
  return switch (status) {
    OrderStatus.pendingPayment => '待付款',
    OrderStatus.pendingReceipt => '待收货',
    OrderStatus.completed => '已完成',
    OrderStatus.cancelled => '已取消',
    _ => status,
  };
}

String formatOrderDateTime(String? value) {
  if (value == null || value.isEmpty) return '';
  return value.replaceFirst('T', ' ').split('.').first;
}

class OrderPreviewItem {
  const OrderPreviewItem({
    required this.cartItemId,
    required this.skuId,
    required this.productId,
    required this.productName,
    required this.coverUrl,
    required this.specName,
    required this.unitPriceCent,
    required this.quantity,
    required this.subtotalCent,
  });

  factory OrderPreviewItem.fromJson(dynamic json) {
    final map = _asMap(json, '订单预览条目');
    return OrderPreviewItem(
      cartItemId: _readInt(map, 'cartItemId'),
      skuId: _readInt(map, 'skuId'),
      productId: _readInt(map, 'productId'),
      productName: _readString(map, 'productName'),
      coverUrl: _readOptionalString(map, 'coverUrl'),
      specName: _readString(map, 'specName'),
      unitPriceCent: _readInt(map, 'unitPriceCent'),
      quantity: _readInt(map, 'quantity'),
      subtotalCent: _readInt(map, 'subtotalCent'),
    );
  }

  final int cartItemId;
  final int skuId;
  final int productId;
  final String productName;
  final String coverUrl;
  final String specName;
  final int unitPriceCent;
  final int quantity;
  final int subtotalCent;
}

class OrderPreview {
  const OrderPreview({
    required this.address,
    required this.items,
    required this.goodsAmountCent,
    required this.shippingFeeCent,
    required this.payableAmountCent,
  });

  factory OrderPreview.fromJson(dynamic json) {
    final map = _asMap(json, '订单预览');
    final rawItems = map['items'];
    if (rawItems is! List) {
      throw ApiException.parsing('订单预览 items 必须是数组');
    }
    if (map['address'] == null) {
      throw ApiException.parsing('订单预览缺少 address');
    }
    return OrderPreview(
      address: Address.fromJson(map['address']),
      items: List<OrderPreviewItem>.unmodifiable(
        rawItems.map(OrderPreviewItem.fromJson),
      ),
      goodsAmountCent: _readInt(map, 'goodsAmountCent'),
      shippingFeeCent: _readInt(map, 'shippingFeeCent'),
      payableAmountCent: _readInt(map, 'payableAmountCent'),
    );
  }

  final Address address;
  final List<OrderPreviewItem> items;
  final int goodsAmountCent;
  final int shippingFeeCent;
  final int payableAmountCent;
}

class OrderItemView {
  const OrderItemView({
    required this.id,
    required this.productId,
    required this.skuId,
    required this.productName,
    required this.coverUrl,
    required this.specName,
    required this.unitPriceCent,
    required this.quantity,
    required this.subtotalCent,
  });

  factory OrderItemView.fromJson(dynamic json) {
    final map = _asMap(json, '订单明细');
    return OrderItemView(
      id: _readInt(map, 'id'),
      productId: _readInt(map, 'productId'),
      skuId: _readInt(map, 'skuId'),
      productName: _readString(map, 'productName'),
      coverUrl: _readOptionalString(map, 'coverUrl'),
      specName: _readString(map, 'specName'),
      unitPriceCent: _readInt(map, 'unitPriceCent'),
      quantity: _readInt(map, 'quantity'),
      subtotalCent: _readInt(map, 'subtotalCent'),
    );
  }

  final int id;
  final int productId;
  final int skuId;
  final String productName;
  final String coverUrl;
  final String specName;
  final int unitPriceCent;
  final int quantity;
  final int subtotalCent;
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.orderNo,
    required this.status,
    required this.goodsAmountCent,
    required this.shippingFeeCent,
    required this.payableAmountCent,
    required this.recipient,
    required this.phone,
    required this.province,
    required this.city,
    required this.district,
    required this.detailAddress,
    required this.createdAt,
    required this.paidAt,
    required this.cancelledAt,
    required this.completedAt,
    required this.items,
  });

  factory OrderModel.fromJson(dynamic json) {
    final map = _asMap(json, '订单');
    final rawItems = map['items'];
    if (rawItems is! List) {
      throw ApiException.parsing('订单 items 必须是数组');
    }
    return OrderModel(
      id: _readInt(map, 'id'),
      orderNo: _readString(map, 'orderNo'),
      status: _readString(map, 'status'),
      goodsAmountCent: _readInt(map, 'goodsAmountCent'),
      shippingFeeCent: _readInt(map, 'shippingFeeCent'),
      payableAmountCent: _readInt(map, 'payableAmountCent'),
      recipient: _readString(map, 'recipient'),
      phone: _readString(map, 'phone'),
      province: _readString(map, 'province'),
      city: _readString(map, 'city'),
      district: _readString(map, 'district'),
      detailAddress: _readString(map, 'detailAddress'),
      createdAt: _readOptionalString(map, 'createdAt'),
      paidAt: _readOptionalNullableString(map, 'paidAt'),
      cancelledAt: _readOptionalNullableString(map, 'cancelledAt'),
      completedAt: _readOptionalNullableString(map, 'completedAt'),
      items: List<OrderItemView>.unmodifiable(rawItems.map(OrderItemView.fromJson)),
    );
  }

  final int id;
  final String orderNo;
  final String status;
  final int goodsAmountCent;
  final int shippingFeeCent;
  final int payableAmountCent;
  final String recipient;
  final String phone;
  final String province;
  final String city;
  final String district;
  final String detailAddress;
  final String createdAt;
  final String? paidAt;
  final String? cancelledAt;
  final String? completedAt;
  final List<OrderItemView> items;

  String get fullAddress => '$province$city$district$detailAddress';
}

Map<String, dynamic> _asMap(dynamic json, String label) {
  if (json is! Map) {
    throw ApiException.parsing('$label 数据必须是对象');
  }
  return Map<String, dynamic>.from(json);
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

String? _readOptionalNullableString(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value == null) return null;
  if (value is String) return value;
  throw ApiException.parsing('字段 $field 必须是字符串或 null');
}
