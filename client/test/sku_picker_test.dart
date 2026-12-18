import 'package:amall/app/theme.dart';
import 'package:amall/core/page_result.dart';
import 'package:amall/features/catalog/product.dart';
import 'package:amall/features/catalog/product_browse_controller.dart';
import 'package:amall/features/catalog/product_detail_page.dart';
import 'package:amall/features/catalog/product_repository.dart';
import 'package:amall/features/catalog/search_page.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingProductRepository implements ProductRepository {
  _RecordingProductRepository({this.detail});

  final ProductDetail? detail;
  final List<Map<String, dynamic>> calls = [];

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
    calls.add({
      'page': page,
      'size': size,
      'section': section,
      'query': query,
      'categoryId': categoryId,
      'sort': sort,
      'minPriceCent': minPriceCent,
      'maxPriceCent': maxPriceCent,
    });
    return PageResult<Product>(
      items: [
        const Product(
          id: 101,
          name: '横线笔记本',
          minPriceCent: 350,
          coverUrl: '/images/products/101-1.png',
          inStock: true,
        ),
      ],
      page: page,
      size: size,
      total: 12,
      hasMore: page < 2,
    );
  }

  @override
  Future<ProductDetail> fetchDetail(int id) async => detail!;
}

ProductDetail _detail() {
  return const ProductDetail(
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
      ProductSku(id: 10102, specName: 'B5 单本', priceCent: 450, stock: 2, inStock: true),
      ProductSku(id: 10103, specName: 'A5 三本装', priceCent: 990, stock: 0, inStock: false),
    ],
  );
}

void main() {
  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('ProductDetailPage SKU selection and quantity', () {
    testWidgets('switches price and stock, bounds quantity and disables sold-out SKU', (
      tester,
    ) async {
      final repo = _RecordingProductRepository(detail: _detail());
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProductDetailPage(productId: 101, repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.widget<Text>(find.byKey(const Key('detail-price'))).data, '¥3.50');
      expect(find.byKey(const Key('detail-selected-sku')), findsOneWidget);
      expect(find.textContaining('A5 单本'), findsWidgets);
      expect(find.text('1'), findsOneWidget);

      await tapKey(tester, 'detail-sku-10102');
      expect(tester.widget<Text>(find.byKey(const Key('detail-price'))).data, '¥4.50');
      expect(find.textContaining('B5 单本'), findsWidgets);
      expect(find.textContaining('库存 2'), findsWidgets);

      await tapKey(tester, 'detail-qty-increase');
      expect(tester.widget<Text>(find.byKey(const Key('detail-qty'))).data, '2');
      await tapKey(tester, 'detail-qty-increase');
      expect(tester.widget<Text>(find.byKey(const Key('detail-qty'))).data, '2');
      expect(
        tester.widget<IconButton>(find.byKey(const Key('detail-qty-increase'))).onPressed,
        isNull,
      );

      await tapKey(tester, 'detail-qty-decrease');
      expect(tester.widget<Text>(find.byKey(const Key('detail-qty'))).data, '1');
      await tapKey(tester, 'detail-sku-10103');
      expect(tester.widget<Text>(find.byKey(const Key('detail-price'))).data, '¥4.50');
      expect(find.text('缺货'), findsOneWidget);
      expect(find.textContaining('库存 0'), findsNothing);
    });
  });

  group('Product filter and pagination reset', () {
    testWidgets('sort and price range filters are sent and preserve search query', (
      tester,
    ) async {
      final repo = _RecordingProductRepository(detail: _detail());
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SearchPage(keyword: '笔记本', productRepository: repo),
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.calls.last['page'], 1);
      expect(repo.calls.last['query'], '笔记本');

      await tester.tap(find.byKey(const Key('search-filter-sort')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('价格升序').last);
      await tester.pumpAndSettle();
      expect(repo.calls.last['page'], 1);
      expect(repo.calls.last['sort'], 'price_asc');
      expect(repo.calls.last['query'], '笔记本');

      await tester.enterText(find.byKey(const Key('search-filter-min-price')), '10');
      await tester.enterText(find.byKey(const Key('search-filter-max-price')), '50');
      await tester.tap(find.byKey(const Key('search-filter-apply')));
      await tester.pumpAndSettle();
      expect(repo.calls.last['page'], 1);
      expect(repo.calls.last['sort'], 'price_asc');
      expect(repo.calls.last['minPriceCent'], 1000);
      expect(repo.calls.last['maxPriceCent'], 5000);
      expect(repo.calls.last['query'], '笔记本');

      final callsBeforeInvalid = repo.calls.length;
      await tester.enterText(find.byKey(const Key('search-filter-min-price')), '80');
      await tester.enterText(find.byKey(const Key('search-filter-max-price')), '20');
      await tester.tap(find.byKey(const Key('search-filter-apply')));
      await tester.pump();
      expect(repo.calls.length, callsBeforeInvalid);
      expect(find.text('最低价不能大于最高价'), findsOneWidget);
    });

    test('changing filter resets paging to page one and keeps category', () async {
      final repo = _RecordingProductRepository(detail: _detail());
      final controller = ProductBrowseController(
        repository: repo,
        filter: const ProductFilter(categoryId: 6),
      );
      addTearDown(controller.dispose);
      await controller.loadInitial();
      expect(repo.calls.last['page'], 1);
      expect(repo.calls.last['categoryId'], 6);

      await controller.loadNext();
      expect(repo.calls.last['page'], 2);

      await controller.applyFilter(
        const ProductFilter(
          categoryId: 6,
          sort: 'price_desc',
          minPriceCent: 500,
          maxPriceCent: 2000,
        ),
      );
      expect(repo.calls.last['page'], 1);
      expect(repo.calls.last['categoryId'], 6);
      expect(repo.calls.last['sort'], 'price_desc');
      expect(repo.calls.last['minPriceCent'], 500);
      expect(repo.calls.last['maxPriceCent'], 2000);
      expect(controller.filter.categoryId, 6);
    });
  });
}
