import 'dart:math';

import 'package:get/get.dart';

import '../../core/api_exception.dart';
import '../auth/session_controller.dart';
import '../cart/cart_controller.dart';
import 'address.dart';
import 'order_controller.dart';
import 'order_models.dart';
import 'order_repository.dart';

class CheckoutController extends GetxController {
  CheckoutController({
    required this.repository,
    required this.sessionController,
    this.cartController,
    this.orderController,
  });

  final OrderRepository repository;
  final SessionController sessionController;
  final CartController? cartController;
  final OrderController? orderController;

  final Rx<Address?> address = Rx<Address?>(null);
  final Rx<OrderPreview?> preview = Rx<OrderPreview?>(null);
  final RxBool loadingPreview = false.obs;
  final RxBool submitting = false.obs;
  final RxnString errorMessage = RxnString();
  final Rxn<OrderModel> createdOrder = Rxn<OrderModel>();

  String? _idempotencyKey;
  String? _signature;
  int _previewGeneration = 0;

  String _signatureFor(int addressId, List<int> cartItemIds) {
    final sorted = List<int>.of(cartItemIds)..sort();
    return '$addressId|${sorted.join(',')}';
  }

  String _newIdempotencyKey() {
    final random = Random.secure();
    final suffix = List.generate(
      16,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    return 'ord-${DateTime.now().microsecondsSinceEpoch}-$suffix';
  }

  Future<bool> loadPreview({
    required int addressId,
    required List<int> cartItemIds,
  }) async {
    final generation = ++_previewGeneration;
    loadingPreview.value = true;
    errorMessage.value = null;
    try {
      final result = await repository.previewOrder(
        addressId: addressId,
        cartItemIds: cartItemIds,
      );
      if (generation != _previewGeneration) return false;
      final signature = _signatureFor(addressId, cartItemIds);
      if (signature != _signature) {
        _signature = signature;
        _idempotencyKey = null;
      }
      preview.value = result;
      address.value = result.address;
      return true;
    } on ApiException catch (error) {
      if (generation != _previewGeneration) return false;
      errorMessage.value = error.message;
      preview.value = null;
      if (error.statusCode == 401 || error.code == 'UNAUTHORIZED') {
        _idempotencyKey = null;
        _signature = null;
      }
      return false;
    } catch (_) {
      if (generation != _previewGeneration) return false;
      errorMessage.value = '订单预览失败，请稍后重试';
      preview.value = null;
      return false;
    } finally {
      if (generation == _previewGeneration) {
        loadingPreview.value = false;
      }
    }
  }

  Future<bool> submit() async {
    if (submitting.value) return false;
    final current = preview.value;
    if (!sessionController.isAuthenticated) {
      errorMessage.value = '登录已过期，请重新登录后操作';
      return false;
    }
    if (current == null) {
      errorMessage.value = '订单信息已变化，请重新确认订单';
      return false;
    }
    final cartItemIds = current.items.map((item) => item.cartItemId).toList();
    final signature = _signatureFor(current.address.id, cartItemIds);
    if (signature != _signature) {
      _signature = signature;
      _idempotencyKey = null;
    }
    _idempotencyKey ??= _newIdempotencyKey();
    final items = current.items
        .map(
          (item) => OrderSubmitItem(
            cartItemId: item.cartItemId,
            skuId: item.skuId,
            quantity: item.quantity,
            unitPriceCent: item.unitPriceCent,
          ),
        )
        .toList(growable: false);
    submitting.value = true;
    errorMessage.value = null;
    try {
      final order = await repository.createOrder(
        idempotencyKey: _idempotencyKey!,
        addressId: current.address.id,
        items: items,
      );
      createdOrder.value = order;
      orderController?.rememberOrder(order);
      _idempotencyKey = null;
      _signature = null;
      await cartController?.sync();
      return true;
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.code == 'UNAUTHORIZED') {
        errorMessage.value = '登录已过期，请重新登录后操作';
        _idempotencyKey = null;
        _signature = null;
        return false;
      }
      if (error.code == 'PRICE_CHANGED' ||
          error.code == 'CART_CHANGED' ||
          error.code == 'OUT_OF_STOCK' ||
          error.code == 'SKU_UNAVAILABLE') {
        errorMessage.value = error.message;
        preview.value = null;
        _idempotencyKey = null;
        _signature = null;
        try {
          await cartController?.sync();
        } catch (_) {
          // Refresh failure does not hide the order change message.
        }
        return false;
      }
      errorMessage.value = error.message;
      return false;
    } catch (_) {
      errorMessage.value = '提交订单失败，请稍后重试';
      return false;
    } finally {
      submitting.value = false;
    }
  }

  void reset() {
    _previewGeneration++;
    preview.value = null;
    errorMessage.value = null;
    _idempotencyKey = null;
    _signature = null;
  }
}
