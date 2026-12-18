import '../auth/auth_http_client.dart';
import 'cart_models.dart';

abstract interface class CartRepository {
  Future<CartView> fetchCart();

  Future<CartView> addItem({required int skuId, required int quantity});

  Future<CartView> updateQuantity(int itemId, int quantity);

  Future<CartView> deleteItem(int itemId);
}

class DioCartRepository implements CartRepository {
  DioCartRepository(this._client);

  final AuthHttpClient _client;

  @override
  Future<CartView> fetchCart() async {
    final data = await _client.getData('/cart/items');
    return CartView.fromJson(data);
  }

  @override
  Future<CartView> addItem({required int skuId, required int quantity}) async {
    final data = await _client.postData(
      '/cart/items',
      data: {'skuId': skuId, 'quantity': quantity},
    );
    return CartView.fromJson(data);
  }

  @override
  Future<CartView> updateQuantity(int itemId, int quantity) async {
    final data = await _client.patchData(
      '/cart/items/$itemId',
      data: {'quantity': quantity},
    );
    return CartView.fromJson(data);
  }

  @override
  Future<CartView> deleteItem(int itemId) async {
    final data = await _client.deleteData('/cart/items/$itemId');
    return CartView.fromJson(data);
  }
}
