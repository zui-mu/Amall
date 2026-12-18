// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:amall/app/theme.dart';
import 'package:amall/core/api_exception.dart';
import 'package:amall/core/page_result.dart';
import 'package:amall/features/auth/auth_models.dart';
import 'package:amall/features/auth/session_controller.dart';
import 'package:amall/features/cart/cart_controller.dart';
import 'package:amall/features/cart/cart_models.dart';
import 'package:amall/features/orders/address.dart';
import 'package:amall/features/orders/address_repository.dart';
import 'package:amall/features/orders/checkout_controller.dart';
import 'package:amall/features/orders/checkout_page.dart';
import 'package:amall/features/orders/order_controller.dart';
import 'package:amall/features/orders/order_models.dart';
import 'package:amall/features/orders/order_repository.dart';
import 'package:amall/features/orders/order_success_page.dart';

Address _address({int id = 1, bool isDefault = true}) {
  return Address(
    id: id,
    recipient: '演示收件人',
    phone: '13800000001',
    province: '演示省',
    city: '演示市',
    district: '演示区',
    detailAddress: '演示大道 1 号',
    isDefault: isDefault,
  );
}

OrderPreview _preview(int addressId) {
  return OrderPreview(
    address: _address(id: addressId),
    items: const [
      OrderPreviewItem(
        cartItemId: 11,
        skuId: 10101,
        productId: 101,
        productName: '横线笔记本',
        coverUrl: '/images/products/101-1.png',
        specName: 'A5 单本',
        unitPriceCent: 350,
        quantity: 3,
        subtotalCent: 1050,
      ),
    ],
    goodsAmountCent: 1050,
    shippingFeeCent: 0,
    payableAmountCent: 1050,
  );
}

OrderModel _order({
  int id = 1,
  String status = OrderStatus.pendingPayment,
  int payable = 1050,
  String orderNo = 'AM202612180001',
}) {
  return OrderModel(
    id: id,
    orderNo: orderNo,
    status: status,
    goodsAmountCent: payable,
    shippingFeeCent: 0,
    payableAmountCent: payable,
    recipient: '演示收件人',
    phone: '13800000001',
    province: '演示省',
    city: '演示市',
    district: '演示区',
    detailAddress: '演示大道 1 号',
    createdAt: '2026-12-18T10:00:00+08:00',
    paidAt: status == OrderStatus.pendingReceipt ? '2026-12-18T10:05:00+08:00' : null,
    cancelledAt: status == OrderStatus.cancelled ? '2026-12-18T10:06:00+08:00' : null,
    completedAt: status == OrderStatus.completed ? '2026-12-18T10:10:00+08:00' : null,
    items: const [
      OrderItemView(
        id: 1,
        productId: 101,
        skuId: 10101,
        productName: '横线笔记本',
        coverUrl: '/images/products/101-1.png',
        specName: 'A5 单本',
        unitPriceCent: 350,
        quantity: 3,
        subtotalCent: 1050,
      ),
    ],
  );
}

class _FakeOrderRepository implements OrderRepository {
  OrderPreview? preview;
  OrderModel? createResult;
  Future<void> Function(String key, int addressId, List<OrderSubmitItem> items)? onCreate;
  final List<String> createKeys = [];
  final List<String?> statusCalls = [];
  final List<OrderModel> stored = [];
  String? actionErrorCode;
  int? actionErrorStatus;
  String actionErrorMessage = '操作失败';

  @override
  Future<OrderPreview> previewOrder({required int addressId, required List<int> cartItemIds}) async {
    return preview ?? _preview(addressId);
  }

  @override
  Future<OrderModel> createOrder({
    required String idempotencyKey,
    required int addressId,
    required List<OrderSubmitItem> items,
  }) async {
    createKeys.add(idempotencyKey);
    if (onCreate != null) {
      await onCreate!(idempotencyKey, addressId, items);
    }
    final result = createResult ?? _order(orderNo: 'AM-$idempotencyKey');
    if (!stored.any((item) => item.id == result.id)) {
      stored.add(result);
    }
    return result;
  }

  @override
  Future<PageResult<OrderModel>> fetchOrders({
    String? status,
    int page = 1,
    int size = 10,
  }) async {
    statusCalls.add(status);
    final filtered = status == null
        ? stored
        : stored.where((order) => order.status == status).toList(growable: false);
    return PageResult<OrderModel>(
      items: filtered,
      page: page,
      size: size,
      total: filtered.length,
      hasMore: false,
    );
  }

  @override
  Future<OrderModel> fetchOrder(int id) async {
    return stored.firstWhere((order) => order.id == id);
  }

  @override
  Future<OrderModel> mockPay(int id) async => _transition(id, OrderStatus.pendingReceipt);

  @override
  Future<OrderModel> cancelOrder(int id) async => _transition(id, OrderStatus.cancelled);

  @override
  Future<OrderModel> confirmOrder(int id) async => _transition(id, OrderStatus.completed);

  OrderModel _transition(int id, String status) {
    if (actionErrorCode != null) {
      throw ApiException(
        ApiErrorType.http,
        actionErrorMessage,
        statusCode: actionErrorStatus ?? 409,
        code: actionErrorCode,
      );
    }
    final index = stored.indexWhere((order) => order.id == id);
    final current = index >= 0 ? stored[index] : _order(id: id);
    final updated = _order(id: id, status: status, payable: current.payableAmountCent, orderNo: current.orderNo);
    if (index >= 0) {
      stored[index] = updated;
    } else {
      stored.add(updated);
    }
    return updated;
  }
}

class _FakeAddressRepository implements AddressRepository {
  _FakeAddressRepository(this.addresses);

  final List<Address> addresses;

  @override
  Future<List<Address>> fetchAddresses() async => List.unmodifiable(addresses);

  @override
  Future<Address> createAddress(AddressDraft draft) async => _address();

  @override
  Future<Address> updateAddress(int id, AddressDraft draft) async => _address(id: id);

  @override
  Future<void> deleteAddress(int id) async {}
}

SessionController _authenticatedSession() {
  final session = SessionController.guest();
  session.status.value = SessionStatus.authenticated;
  session.user.value = const AuthUser(
    id: 1,
    account: 'demo_a',
    nickname: '拾光用户A',
    avatarUrl: '',
  );
  return session;
}

CartController _cartWithOneSelectedItem() {
  final cart = CartController.guest();
  cart.sessionController.status.value = SessionStatus.authenticated;
  cart.sessionController.user.value = const AuthUser(
    id: 1,
    account: 'demo_a',
    nickname: '拾光用户A',
    avatarUrl: '',
  );
  cart.items.assignAll(const [
    CartItem(
      id: 11,
      skuId: 10101,
      productId: 101,
      productName: '横线笔记本',
      specName: 'A5 单本',
      coverUrl: '/images/products/101-1.png',
      priceCent: 350,
      stock: 200,
      quantity: 3,
      subtotalCent: 1050,
      available: true,
      productStatus: 'ON_SALE',
      skuStatus: 'ON_SALE',
    ),
  ]);
  cart.selectedIds.assignAll(const [11]);
  return cart;
}

void main() {
  group('CheckoutController idempotency and error safety', () {
    test('timeout retry reuses the same Idempotency-Key and changed address gets a new key', () async {
      final repo = _FakeOrderRepository();
      var calls = 0;
      repo.onCreate = (key, addressId, items) async {
        calls++;
        if (calls == 1) {
          throw const ApiException(ApiErrorType.timeout, '请求超时，请稍后重试');
        }
      };
      final checkout = CheckoutController(
        repository: repo,
        sessionController: _authenticatedSession(),
      );
      addTearDown(checkout.dispose);

      expect(await checkout.loadPreview(addressId: 1, cartItemIds: [11]), isTrue);
      expect(checkout.preview.value!.payableAmountCent, 1050);

      expect(await checkout.submit(), isFalse);
      expect(checkout.createdOrder.value, isNull);
      expect(checkout.errorMessage.value, '请求超时，请稍后重试');
      expect(repo.createKeys, hasLength(1));
      final firstKey = repo.createKeys.first;

      expect(await checkout.submit(), isTrue);
      expect(repo.createKeys, hasLength(2));
      expect(repo.createKeys[1], firstKey);
      expect(checkout.createdOrder.value, isNotNull);

      expect(await checkout.loadPreview(addressId: 2, cartItemIds: [11]), isTrue);
      expect(await checkout.submit(), isTrue);
      expect(repo.createKeys, hasLength(3));
      expect(repo.createKeys[2], isNot(firstKey));
    });

    test('401 keeps the message and never automatically replays the order request', () async {
      final repo = _FakeOrderRepository();
      repo.onCreate = (key, addressId, items) async {
        throw const ApiException(
          ApiErrorType.http,
          '未登录或会话已过期',
          statusCode: 401,
          code: 'UNAUTHORIZED',
        );
      };
      final session = _authenticatedSession();
      final checkout = CheckoutController(repository: repo, sessionController: session);
      addTearDown(checkout.dispose);
      await checkout.loadPreview(addressId: 1, cartItemIds: [11]);

      expect(await checkout.submit(), isFalse);
      expect(repo.createKeys, hasLength(1));
      expect(checkout.errorMessage.value, contains('登录'));
      expect(checkout.submitting.value, isFalse);
      expect(checkout.createdOrder.value, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(repo.createKeys, hasLength(1));

      session.status.value = SessionStatus.guest;
      expect(await checkout.submit(), isFalse);
      expect(repo.createKeys, hasLength(1));
    });

    test('price change invalidates preview and requires re-preview with a fresh key', () async {
      final repo = _FakeOrderRepository();
      var fail = true;
      repo.onCreate = (key, addressId, items) async {
        if (fail) {
          fail = false;
          throw const ApiException(
            ApiErrorType.http,
            '商品价格已变化，请重新确认',
            statusCode: 409,
            code: 'PRICE_CHANGED',
          );
        }
      };
      final checkout = CheckoutController(
        repository: repo,
        sessionController: _authenticatedSession(),
      );
      addTearDown(checkout.dispose);
      await checkout.loadPreview(addressId: 1, cartItemIds: [11]);

      expect(await checkout.submit(), isFalse);
      expect(checkout.preview.value, isNull);
      expect(checkout.errorMessage.value, contains('价格'));
      expect(repo.createKeys, hasLength(1));
      final oldKey = repo.createKeys.first;

      expect(await checkout.submit(), isFalse);
      expect(repo.createKeys, hasLength(1));

      expect(await checkout.loadPreview(addressId: 1, cartItemIds: [11]), isTrue);
      expect(await checkout.submit(), isTrue);
      expect(repo.createKeys, hasLength(2));
      expect(repo.createKeys[1], isNot(oldKey));
    });
  });

  group('OrderController state and cache', () {
    test('loads filters, updates statuses, and clears cache on account change', () async {
      final repo = _FakeOrderRepository();
      repo.stored.addAll([
        _order(id: 1, status: OrderStatus.pendingPayment, payable: 1050, orderNo: 'AM1'),
        _order(id: 2, status: OrderStatus.completed, payable: 900, orderNo: 'AM2'),
      ]);
      final session = SessionController.guest();
      session.status.value = SessionStatus.authenticated;
      session.user.value = const AuthUser(id: 1, account: 'demo_a', nickname: 'A', avatarUrl: '');
      final controller = OrderController(repository: repo, sessionController: session);
      controller.onInit();
      addTearDown(() {
        controller.onClose();
        controller.dispose();
      });

      await controller.loadOrders();
      expect(controller.orders, hasLength(2));
      expect(repo.statusCalls.last, isNull);

      await controller.loadOrders(status: OrderStatus.completed);
      expect(controller.orders, hasLength(1));
      expect(controller.currentStatus.value, OrderStatus.completed);
      expect(repo.statusCalls.last, OrderStatus.completed);

      final updated = await controller.mockPay(1);
      expect(updated?.status, OrderStatus.pendingReceipt);
      expect(controller.cachedOrder(1)?.status, OrderStatus.pendingReceipt);

      repo.actionErrorCode = 'INVALID_ORDER_STATE';
      repo.actionErrorStatus = 409;
      repo.actionErrorMessage = '订单当前状态不可取消';
      expect(await controller.cancelOrder(2), isNull);
      expect(controller.errorMessage.value, '订单当前状态不可取消');
      repo.actionErrorCode = null;

      session.user.value = const AuthUser(id: 2, account: 'demo_b', nickname: 'B', avatarUrl: '');
      expect(controller.orders, isEmpty);
      expect(controller.cachedOrder(1), isNull);
      expect(controller.currentStatus.value, isNull);
    });
  });

  group('CheckoutPage to OrderSuccessPage', () {
    testWidgets('previews 1050 cents, submits once, and navigates to success', (tester) async {
      final repo = _FakeOrderRepository();
      repo.createResult = _order(orderNo: 'AM-CHECKOUT-001');
      final session = _authenticatedSession();
      final cart = _cartWithOneSelectedItem();
      final orderController = OrderController(repository: repo, sessionController: session);
      addTearDown(() {
        cart.dispose();
        orderController.dispose();
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CheckoutPage(
            sessionController: session,
            cartController: cart,
            orderController: orderController,
            orderRepository: repo,
            addressRepository: _FakeAddressRepository([_address()]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('checkout-demo-notice')), findsOneWidget);
      expect(find.text('教学演示 · 模拟交易，不会产生真实扣款'), findsOneWidget);
      expect(find.byKey(const Key('checkout-payable')), findsOneWidget);
      expect(find.text('¥10.50'), findsWidgets);
      expect(find.text('横线笔记本'), findsOneWidget);
      expect(find.text('A5 单本 × 3'), findsOneWidget);

      final submit = find.byKey(const Key('checkout-submit'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repo.createKeys, hasLength(1));
      expect(find.byType(OrderSuccessPage), findsOneWidget);
      expect(find.text('下单成功'), findsWidgets);
      expect(find.byKey(const Key('order-success-no')), findsOneWidget);
      expect(find.text('AM-CHECKOUT-001'), findsOneWidget);
    });
  });
}
