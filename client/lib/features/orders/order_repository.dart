import '../../core/page_result.dart';
import '../auth/auth_http_client.dart';
import 'order_models.dart';

class OrderSubmitItem {
  const OrderSubmitItem({
    required this.cartItemId,
    required this.skuId,
    required this.quantity,
    required this.unitPriceCent,
  });

  final int cartItemId;
  final int skuId;
  final int quantity;
  final int unitPriceCent;

  Map<String, dynamic> toJson() => {
    'cartItemId': cartItemId,
    'skuId': skuId,
    'quantity': quantity,
    'unitPriceCent': unitPriceCent,
  };
}

abstract interface class OrderRepository {
  Future<OrderPreview> previewOrder({
    required int addressId,
    required List<int> cartItemIds,
  });

  Future<OrderModel> createOrder({
    required String idempotencyKey,
    required int addressId,
    required List<OrderSubmitItem> items,
  });

  Future<PageResult<OrderModel>> fetchOrders({
    String? status,
    int page = 1,
    int size = 10,
  });

  Future<OrderModel> fetchOrder(int id);

  Future<OrderModel> mockPay(int id);

  Future<OrderModel> cancelOrder(int id);

  Future<OrderModel> confirmOrder(int id);
}

class DioOrderRepository implements OrderRepository {
  DioOrderRepository(this._client);

  final AuthHttpClient _client;

  @override
  Future<OrderPreview> previewOrder({
    required int addressId,
    required List<int> cartItemIds,
  }) async {
    final data = await _client.postData(
      '/orders/preview',
      data: {'addressId': addressId, 'cartItemIds': cartItemIds},
    );
    return OrderPreview.fromJson(data);
  }

  @override
  Future<OrderModel> createOrder({
    required String idempotencyKey,
    required int addressId,
    required List<OrderSubmitItem> items,
  }) async {
    final data = await _client.postData(
      '/orders',
      data: {
        'addressId': addressId,
        'items': items.map((item) => item.toJson()).toList(growable: false),
      },
      extraHeaders: {'Idempotency-Key': idempotencyKey},
    );
    return OrderModel.fromJson(data);
  }

  @override
  Future<PageResult<OrderModel>> fetchOrders({
    String? status,
    int page = 1,
    int size = 10,
  }) async {
    final query = <String, dynamic>{'page': page, 'size': size};
    final normalized = status?.trim();
    if (normalized != null && normalized.isNotEmpty) {
      query['status'] = normalized;
    }
    final data = await _client.getData('/orders', queryParameters: query);
    return PageResult.fromJson(data, OrderModel.fromJson);
  }

  @override
  Future<OrderModel> fetchOrder(int id) async {
    final data = await _client.getData('/orders/$id');
    return OrderModel.fromJson(data);
  }

  @override
  Future<OrderModel> mockPay(int id) async {
    final data = await _client.postData('/orders/$id/mock-pay');
    return OrderModel.fromJson(data);
  }

  @override
  Future<OrderModel> cancelOrder(int id) async {
    final data = await _client.postData('/orders/$id/cancel');
    return OrderModel.fromJson(data);
  }

  @override
  Future<OrderModel> confirmOrder(int id) async {
    final data = await _client.postData('/orders/$id/confirm');
    return OrderModel.fromJson(data);
  }
}
