import 'package:amall/app/theme.dart';
import 'package:amall/core/api_exception.dart';
import 'package:amall/core/page_result.dart';
import 'package:amall/features/catalog/product.dart';
import 'package:amall/features/catalog/product_repository.dart';
import 'package:amall/features/catalog/products_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class _ControlledProductRepository implements ProductRepository {
  int callCount = 0;
  int priceCent = 350;
  bool failNextRequest = true;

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
    callCount++;
    if (failNextRequest) {
      failNextRequest = false;
      throw const ApiException(ApiErrorType.network, '网络连接失败，请检查网络后重试');
    }
    final items = <Product>[
      Product(
        id: 101,
        name: '横线笔记本',
        minPriceCent: priceCent,
        coverUrl: '',
        inStock: true,
      ),
      for (var index = 1; index < size; index++)
        Product(
          id: 101 + index,
          name: '商品 ${101 + index}',
          minPriceCent: 1000 + index * 100,
          coverUrl: '',
          inStock: true,
        ),
    ];
    return PageResult<Product>(
      items: items,
      page: page,
      size: size,
      total: 36,
      hasMore: true,
    );
  }

  @override
  Future<ProductDetail> fetchDetail(int id) async {
    return ProductDetail(
      id: id,
      categoryId: 6,
      categoryName: '文具办公',
      name: '横线笔记本',
      description: '商品描述',
      coverUrl: '',
      images: const <String>[],
      minPriceCent: priceCent,
      inStock: true,
      skus: const <ProductSku>[],
    );
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('商品页完成失败重试与价格变化刷新流程', (tester) async {
    final repository = _ControlledProductRepository();

    Widget buildPage(Key key) {
      return MaterialApp(
        theme: AppTheme.light,
        home: ProductsPage(key: key, repository: repository),
      );
    }

    await tester.pumpWidget(buildPage(UniqueKey()));
    await tester.pumpAndSettle();

    expect(repository.callCount, 1);
    expect(find.text('商品加载失败'), findsOneWidget);
    expect(find.byKey(const Key('products-retry')), findsOneWidget);

    await tester.tap(find.byKey(const Key('products-retry')));
    await tester.pumpAndSettle();

    expect(repository.callCount, 2);
    final card101 = find.byKey(const Key('product-card-101'));
    expect(card101, findsOneWidget);
    expect(
      find.descendant(of: card101, matching: find.text('横线笔记本')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card101, matching: find.text('¥3.50')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card101, matching: find.text('有货')),
      findsOneWidget,
    );
    expect(find.text('共 36 件商品'), findsOneWidget);

    repository.priceCent = 400;
    await tester.pumpWidget(buildPage(UniqueKey()));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('product-card-101')),
        matching: find.text('横线笔记本'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('product-card-101')),
        matching: find.text('¥4.00'),
      ),
      findsOneWidget,
    );
    expect(find.text('¥3.50'), findsNothing);

    repository.priceCent = 350;
    await tester.pumpWidget(buildPage(UniqueKey()));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('product-card-101')),
        matching: find.text('横线笔记本'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('product-card-101')),
        matching: find.text('¥3.50'),
      ),
      findsOneWidget,
    );
    expect(find.text('¥4.00'), findsNothing);
  });
}
