import 'package:amall/app/routes.dart';
import 'package:amall/app/theme.dart';
import 'package:amall/core/api_exception.dart';
import 'package:amall/core/page_result.dart';
import 'package:amall/features/auth/auth_models.dart';
import 'package:amall/features/auth/session_controller.dart';
import 'package:amall/features/cart/cart_controller.dart';
import 'package:amall/features/cart/cart_models.dart';
import 'package:amall/features/cart/cart_page.dart';
import 'package:amall/features/cart/cart_repository.dart';
import 'package:amall/features/catalog/product.dart';
import 'package:amall/features/catalog/product_detail_page.dart';
import 'package:amall/features/catalog/product_repository.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCartRepository implements CartRepository {
  final List<CartItem> items = [];
  int _nextId = 1;
  bool failNextUpdate = false;

  CartView _view() {
    return CartView(
      items: List.unmodifiable(items),
      totalQuantity: items.fold(0, (sum, item) => sum + item.quantity),
      totalAmountCent: items.fold(0, (sum, item) => sum + item.subtotalCent),
    );
  }

  int _priceFor(int skuId) => switch (skuId) {
    10101 => 350,
    10102 => 450,
    10103 => 990,
    _ => 100,
  };

  @override
  Future<CartView> fetchCart() async => _view();

  @override
  Future<CartView> addItem({required int skuId, required int quantity}) async {
    final index = items.indexWhere((item) => item.skuId == skuId);
    if (index >= 0) {
      final old = items[index];
      final newQuantity = old.quantity + quantity;
      items[index] = _copyQuantity(old, newQuantity);
    } else {
      final price = _priceFor(skuId);
      items.add(
        CartItem(
          id: _nextId++,
          skuId: skuId,
          productId: 101,
          productName: '横线笔记本',
          specName: '规格 $skuId',
          coverUrl: '/images/products/101-1.png',
          priceCent: price,
          stock: 10,
          quantity: quantity,
          subtotalCent: price * quantity,
          available: true,
          productStatus: 'ON_SALE',
          skuStatus: 'ON_SALE',
        ),
      );
    }
    return _view();
  }

  @override
  Future<CartView> updateQuantity(int itemId, int quantity) async {
    if (failNextUpdate) {
      failNextUpdate = false;
      throw const ApiException(ApiErrorType.network, '网络请求失败');
    }
    final index = items.indexWhere((item) => item.id == itemId);
    if (index >= 0) {
      items[index] = _copyQuantity(items[index], quantity);
    }
    return _view();
  }

  @override
  Future<CartView> deleteItem(int itemId) async {
    items.removeWhere((item) => item.id == itemId);
    return _view();
  }

  CartItem _copyQuantity(CartItem item, int quantity) {
    return CartItem(
      id: item.id,
      skuId: item.skuId,
      productId: item.productId,
      productName: item.productName,
      specName: item.specName,
      coverUrl: item.coverUrl,
      priceCent: item.priceCent,
      stock: item.stock,
      quantity: quantity,
      subtotalCent: item.priceCent * quantity,
      available: item.available,
      productStatus: item.productStatus,
      skuStatus: item.skuStatus,
    );
  }
}

class _StaticProductRepository implements ProductRepository {
  _StaticProductRepository(this.detail);

  final ProductDetail detail;

  @override
  Future<PageResult<Product>> fetchPage({
    int page = 1,
    int size = 10,
    String? section,
    String? query,
    int? categoryId,
    String? sort,
    int? minPriceCent,
    int? maxPriceCent,
  }) async {
    return const PageResult<Product>(
      items: [],
      page: 1,
      size: 10,
      total: 0,
      hasMore: false,
    );
  }

  @override
  Future<ProductDetail> fetchDetail(int id) async => detail;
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

void main() {
  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('CartController', () {
    test('sync loads server cart and selection totals use integer cents', () async {
      final repo = _FakeCartRepository();
      await repo.addItem(skuId: 10101, quantity: 3);
      await repo.addItem(skuId: 10102, quantity: 2);
      repo.items.add(
        const CartItem(
          id: 99,
          skuId: 999,
          productId: 101,
          productName: '下架商品',
          specName: '默认',
          coverUrl: '',
          priceCent: 100,
          stock: 0,
          quantity: 1,
          subtotalCent: 100,
          available: false,
          productStatus: 'ON_SALE',
          skuStatus: 'ON_SALE',
        ),
      );
      final session = _authenticatedSession();
      final controller = CartController(repository: repo, sessionController: session);
      addTearDown(controller.dispose);

      await controller.sync();
      expect(controller.items, hasLength(3));
      expect(controller.totalQuantity, 6);
      expect(controller.selectedAmountCent, 0);

      final item1 = controller.items[0];
      final item2 = controller.items[1];
      controller.toggleSelected(item1.id, true);
      expect(controller.selectedAmountCent, 1050);
      expect(controller.selectedQuantity, 3);

      controller.toggleSelected(item2.id, true);
      expect(controller.selectedAmountCent, 1950);
      expect(controller.selectedQuantity, 5);
      expect(controller.allSelected, isTrue);

      controller.setAllSelected(false);
      expect(controller.selectedAmountCent, 0);
      controller.setAllSelected(true);
      expect(controller.selectedAmountCent, 1950);
      controller.toggleSelected(item2.id, false);
      expect(controller.selectedAmountCent, 1050);
    });

    test('add merges same sku, keeps different skus, and auto-selects added item', () async {
      final repo = _FakeCartRepository();
      final controller = CartController(
        repository: repo,
        sessionController: _authenticatedSession(),
      );
      addTearDown(controller.dispose);

      expect(await controller.addItem(skuId: 10101, quantity: 3), isTrue);
      expect(controller.items, hasLength(1));
      expect(controller.items.single.quantity, 3);
      expect(controller.selectedAmountCent, 1050);

      expect(await controller.addItem(skuId: 10101, quantity: 1), isTrue);
      expect(controller.items, hasLength(1));
      expect(controller.items.single.quantity, 4);
      expect(controller.selectedAmountCent, 1400);

      expect(await controller.addItem(skuId: 10102, quantity: 2), isTrue);
      expect(controller.items, hasLength(2));
      expect(controller.selectedAmountCent, 2300);
    });

    test('failed quantity update keeps confirmed state and logout clears local cart', () async {
      final repo = _FakeCartRepository();
      final controller = CartController(
        repository: repo,
        sessionController: _authenticatedSession(),
      );
      controller.onInit();
      addTearDown(() {
        controller.onClose();
        controller.dispose();
      });
      await controller.addItem(skuId: 10101, quantity: 2);
      expect(controller.selectedAmountCent, 700);
      final itemId = controller.items.single.id;

      repo.failNextUpdate = true;
      expect(await controller.updateQuantity(itemId, 3), isFalse);
      expect(controller.items.single.quantity, 2);
      expect(controller.selectedAmountCent, 700);
      expect(controller.errorMessage.value, '网络请求失败');

      expect(await controller.updateQuantity(itemId, 3), isTrue);
      expect(controller.items.single.quantity, 3);
      expect(controller.selectedAmountCent, 1050);

      expect(await controller.deleteItem(itemId), isTrue);
      expect(controller.items, isEmpty);

      await controller.addItem(skuId: 10101, quantity: 2);
      expect(controller.items, isNotEmpty);
      expect(controller.totalQuantity, 2);
      controller.sessionController.status.value = SessionStatus.guest;
      expect(controller.items, isEmpty);
      expect(controller.selectedAmountCent, 0);
      expect(controller.totalQuantity, 0);
    });
  });

  group('CartPage and guest add-to-cart flow', () {
    testWidgets('cart page shows item rows, selection total and selects all', (tester) async {
      final repo = _FakeCartRepository();
      final session = _authenticatedSession();
      final controller = CartController(repository: repo, sessionController: session);
      addTearDown(controller.dispose);
      await controller.addItem(skuId: 10101, quantity: 3);
      await controller.addItem(skuId: 10102, quantity: 2);
      controller.toggleSelected(controller.items[0].id, true);
      controller.toggleSelected(controller.items[1].id, false);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: CartPage(
              onBrowse: () {},
              cartController: controller,
              sessionController: session,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cart-list')), findsOneWidget);
      expect(find.text('合计 ¥10.50'), findsOneWidget);
      expect(find.text('规格 10101'), findsOneWidget);
      expect(find.text('规格 10102'), findsOneWidget);

      await tapKey(tester, 'cart-select-${controller.items[1].id}');
      expect(find.text('合计 ¥19.50'), findsOneWidget);

      await tapKey(tester, 'cart-select-all');
      expect(find.text('合计 ¥0.00'), findsOneWidget);
      await tapKey(tester, 'cart-select-all');
      expect(find.text('合计 ¥19.50'), findsOneWidget);
    });

    testWidgets('guest add opens login, returns with selection and quantity, then confirms add', (
      tester,
    ) async {
      final session = SessionController.guest();
      final cartRepo = _FakeCartRepository();
      final cart = CartController(repository: cartRepo, sessionController: session);
      addTearDown(cart.dispose);
      final productRepo = _StaticProductRepository(
        const ProductDetail(
          id: 101,
          categoryId: 6,
          categoryName: '文具办公',
          name: '横线笔记本',
          description: 'A5 规格横线内页笔记本',
          coverUrl: '/images/products/101-1.png',
          images: ['/images/products/101-1.png'],
          minPriceCent: 350,
          inStock: true,
          skus: [
            ProductSku(id: 10101, specName: 'A5 单本', priceCent: 350, stock: 5, inStock: true),
            ProductSku(id: 10102, specName: 'B5 单本', priceCent: 450, stock: 5, inStock: true),
            ProductSku(id: 10103, specName: 'A5 三本装', priceCent: 990, stock: 5, inStock: true),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProductDetailPage(
            productId: 101,
            repository: productRepo,
            cartController: cart,
            sessionController: session,
          ),
          onGenerateRoute: (settings) {
            if (settings.name == AppRoutes.login) {
              return MaterialPageRoute<bool>(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      key: const Key('fake-login-ok'),
                      onPressed: () {
                        session.status.value = SessionStatus.authenticated;
                        session.user.value = const AuthUser(
                          id: 1,
                          account: 'demo_a',
                          nickname: '拾光用户A',
                          avatarUrl: '',
                        );
                        Navigator.of(context).pop(true);
                      },
                      child: const Text('登录成功'),
                    ),
                  ),
                ),
              );
            }
            return null;
          },
        ),
      );
      await tester.pumpAndSettle();

      await tapKey(tester, 'detail-sku-10101');
      await tapKey(tester, 'detail-qty-increase');
      await tapKey(tester, 'detail-qty-increase');
      expect(tester.widget<Text>(find.byKey(const Key('detail-qty'))).data, '3');
      expect(tester.widget<Text>(find.byKey(const Key('detail-price'))).data, '¥3.50');

      await tapKey(tester, 'detail-add-cart');
      expect(find.byKey(const Key('fake-login-ok')), findsOneWidget);
      expect(cartRepo.items, isEmpty);

      await tapKey(tester, 'fake-login-ok');
      expect(find.byKey(const Key('detail-add-cart')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('detail-qty'))).data, '3');
      expect(tester.widget<Text>(find.byKey(const Key('detail-price'))).data, '¥3.50');
      expect(cartRepo.items, isEmpty);

      await tapKey(tester, 'detail-add-cart');
      expect(cartRepo.items, hasLength(1));
      expect(cartRepo.items.single.skuId, 10101);
      expect(cartRepo.items.single.quantity, 3);
      expect(cart.items.single.subtotalCent, 1050);
      expect(cart.selectedAmountCent, 1050);
    });
  });
}
