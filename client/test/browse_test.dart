import 'dart:async';

import 'package:amall/app/app.dart';
import 'package:amall/app/routes.dart';
import 'package:amall/app/theme.dart';
import 'package:amall/core/api_client.dart';
import 'package:amall/core/api_exception.dart';
import 'package:amall/core/page_result.dart';
import 'package:amall/features/catalog/category_page.dart';
import 'package:amall/features/catalog/product.dart';
import 'package:amall/features/catalog/product_browse_controller.dart';
import 'package:amall/features/catalog/product_detail_page.dart';
import 'package:amall/features/catalog/product_repository.dart';
import 'package:amall/features/catalog/search_page.dart';
import 'package:amall/features/home/home_page.dart';
import 'package:amall/features/home/home_repository.dart';
import 'package:amall/features/home/models/banner_item.dart';
import 'package:amall/features/home/models/category_item.dart';
import 'package:amall/features/home/models/home_section.dart';
import 'package:amall/features/home/section_page.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'support/home_test_data.dart';

class _FakeApiClient implements ApiClient {
  _FakeApiClient(this.onGetData);

  final Future<dynamic> Function(
    String path,
    Map<String, dynamic>? queryParameters,
  )
  onGetData;
  String? lastPath;
  Map<String, dynamic>? lastQuery;

  @override
  Future<dynamic> getData(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) {
    lastPath = path;
    lastQuery = queryParameters;
    return onGetData(path, queryParameters);
  }
}

class _FakeHomeRepository implements HomeRepository {
  _FakeHomeRepository({
    List<BannerItem>? banners,
    List<CategoryItem>? categories,
    List<HomeSection>? sections,
  }) : banners = banners ?? fixtureBanners(),
       categories = categories ?? fixtureCategories(),
       sections = sections ?? fixtureSections();

  final List<BannerItem> banners;
  final List<CategoryItem> categories;
  final List<HomeSection> sections;
  int bannersCalls = 0;
  int categoriesCalls = 0;
  int sectionsCalls = 0;

  @override
  Future<List<BannerItem>> fetchBanners() async {
    bannersCalls++;
    return banners;
  }

  @override
  Future<List<CategoryItem>> fetchCategories() async {
    categoriesCalls++;
    return categories;
  }

  @override
  Future<List<HomeSection>> fetchSections() async {
    sectionsCalls++;
    return sections;
  }
}

typedef _PageHandler = Future<PageResult<Product>> Function(
  int call,
  int page,
  int size,
  String? section,
  String? query,
  int? categoryId,
);

typedef _DetailHandler = Future<ProductDetail> Function(int call, int id);

class _FakeProductRepository implements ProductRepository {
  _FakeProductRepository({this.onFetchPage, this.onFetchDetail});

  _PageHandler? onFetchPage;
  _DetailHandler? onFetchDetail;
  int pageCalls = 0;
  int detailCalls = 0;
  final List<Map<String, Object?>> requests = [];
  final List<int> detailRequests = [];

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
  }) {
    pageCalls++;
    requests.add({
      'page': page,
      'size': size,
      'section': section,
      'query': query,
      'categoryId': categoryId,
    });
    final handler = onFetchPage;
    if (handler == null) {
      return Future.value(
        PageResult<Product>(
          items: const [],
          page: page,
          size: size,
          total: 0,
          hasMore: false,
        ),
      );
    }
    return handler(pageCalls, page, size, section, query, categoryId);
  }

  @override
  Future<ProductDetail> fetchDetail(int id) {
    detailCalls++;
    detailRequests.add(id);
    final handler = onFetchDetail;
    if (handler == null) {
      return Future.value(_detail101());
    }
    return handler(detailCalls, id);
  }
}

Product _product(
  int id, {
  String? name,
  int minPriceCent = 350,
  bool inStock = true,
}) {
  return Product(
    id: id,
    name: name ?? (id == 101 ? '横线笔记本' : '商品 $id'),
    minPriceCent: minPriceCent,
    coverUrl: '',
    inStock: inStock,
  );
}

ProductDetail _detail101({bool inStock = true}) {
  return ProductDetail(
    id: 101,
    categoryId: 6,
    categoryName: '文具办公',
    name: '横线笔记本',
    description: 'A5 规格横线内页笔记本，纸张顺滑不洇墨，适合课堂笔记与日常记录。',
    coverUrl: '/images/products/101-1.png',
    images: const ['/images/products/101-1.png', '/images/products/101-2.png'],
    minPriceCent: 350,
    inStock: inStock,
    skus: [
      ProductSku(
        id: 10101,
        specName: 'A5 单本',
        priceCent: 350,
        stock: inStock ? 200 : 0,
        inStock: inStock,
      ),
      ProductSku(
        id: 10102,
        specName: 'B5 单本',
        priceCent: 450,
        stock: inStock ? 150 : 0,
        inStock: inStock,
      ),
      ProductSku(
        id: 10103,
        specName: 'A5 三本装',
        priceCent: 990,
        stock: inStock ? 80 : 0,
        inStock: inStock,
      ),
    ],
  );
}

PageResult<Product> _pageOf(
  List<Product> items, {
  int page = 1,
  int size = 10,
  int? total,
  bool? hasMore,
}) {
  final resolvedTotal = total ?? items.length;
  return PageResult<Product>(
    items: items,
    page: page,
    size: size,
    total: resolvedTotal,
    hasMore: hasMore ?? page * size < resolvedTotal,
  );
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required _FakeProductRepository productRepository,
  _FakeHomeRepository? homeRepository,
}) async {
  await tester.pumpWidget(
    AmallApp(
      productRepository: productRepository,
      homeRepository: homeRepository ?? _FakeHomeRepository(),
    ),
  );
  await tester.pumpAndSettle();
}

NavigatorState _navigator(WidgetTester tester) {
  return tester.state<NavigatorState>(find.byType(Navigator));
}

Future<void> _setViewport(
  WidgetTester tester, {
  Size size = const Size(430, 932),
}) async {
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
}

void main() {
  group('ProductDetail model and ProductRepository', () {
    test('ProductDetail parses images, skus and falls back to cover', () {
      final detail = ProductDetail.fromJson({
        'id': 101,
        'categoryId': 6,
        'categoryName': '文具办公',
        'name': '横线笔记本',
        'description': '描述',
        'coverUrl': '/images/products/101-1.png',
        'images': [
          '/images/products/101-1.png',
          ' /images/products/101-2.png ',
        ],
        'minPriceCent': 350,
        'inStock': true,
        'skus': [
          {
            'id': 10101,
            'specName': 'A5 单本',
            'priceCent': 350,
            'stock': 200,
            'inStock': true,
          },
        ],
      });
      expect(detail.id, 101);
      expect(detail.categoryName, '文具办公');
      expect(detail.images, [
        '/images/products/101-1.png',
        '/images/products/101-2.png',
      ]);
      expect(detail.minPriceCent, 350);
      expect(detail.inStock, isTrue);
      expect(detail.skus.single.specName, 'A5 单本');
      expect(detail.skus.single.priceCent, 350);

      final fallback = ProductDetail.fromJson({
        'id': 101,
        'categoryId': 6,
        'categoryName': '文具办公',
        'name': '横线笔记本',
        'description': '',
        'coverUrl': '/images/products/101-1.png',
        'images': <Object>[],
        'minPriceCent': 350,
        'inStock': false,
        'skus': <Object>[],
      });
      expect(fallback.images, ['/images/products/101-1.png']);
      expect(fallback.inStock, isFalse);
    });

    test('ProductDetail rejects invalid types', () {
      expect(
        () => ProductDetail.fromJson({
          'id': '101',
          'categoryId': 6,
          'categoryName': '文具办公',
          'name': '横线笔记本',
          'description': '',
          'coverUrl': '',
          'images': <Object>[],
          'minPriceCent': 350,
          'inStock': true,
          'skus': <Object>[],
        }),
        throwsA(isA<ApiException>()),
      );
    });

    test(
      'repository sends query/categoryId filters and fetches detail',
      () async {
        final apiClient = _FakeApiClient((path, query) async {
          if (path == '/products/101') {
            return {
              'id': 101,
              'categoryId': 6,
              'categoryName': '文具办公',
              'name': '横线笔记本',
              'description': '描述',
              'coverUrl': '/images/products/101-1.png',
              'images': ['/images/products/101-1.png'],
              'minPriceCent': 350,
              'inStock': true,
              'skus': <Object>[],
            };
          }
          return {
            'items': <Object>[],
            'page': 2,
            'size': 5,
            'total': 0,
            'hasMore': false,
          };
        });
        final repository = DioProductRepository(apiClient);

        await repository.fetchPage(
          page: 2,
          size: 5,
          section: ' special ',
          query: ' 笔记本 ',
          categoryId: 6,
        );
        expect(apiClient.lastPath, '/products');
        expect(apiClient.lastQuery, {
          'page': 2,
          'size': 5,
          'section': 'special',
          'query': '笔记本',
          'categoryId': 6,
        });

        final detail = await repository.fetchDetail(101);
        expect(apiClient.lastPath, '/products/101');
        expect(detail.name, '横线笔记本');
        expect(detail.minPriceCent, 350);
      },
    );
  });

  group('ProductBrowseController', () {
    test('loads pages with dedupe until no more pages', () async {
      final all = [
        _product(101),
        _product(102),
        _product(103),
        _product(104),
        _product(105),
      ];
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) async {
          if (page == 1) {
            return _pageOf(all.sublist(0, 2), page: 1, size: size, total: 5);
          }
          if (page == 2) {
            return _pageOf(
              [_product(102), _product(103), _product(104)],
              page: 2,
              size: size,
              total: 5,
            );
          }
          return _pageOf(
            [_product(104), _product(105)],
            page: 3,
            size: size,
            total: 5,
          );
        },
      );
      final controller = ProductBrowseController(
        repository: repo,
        filter: const ProductFilter(categoryId: 6),
        pageSize: 2,
      );

      await controller.loadInitial();
      expect(controller.state.items.map((p) => p.id), [101, 102]);
      expect(controller.state.hasMore, isTrue);

      await controller.loadNext();
      expect(controller.state.items.map((p) => p.id), [101, 102, 103, 104]);
      expect(controller.state.loadedPage, 2);
      expect(controller.state.hasMore, isTrue);

      await controller.loadNext();
      expect(controller.state.items.map((p) => p.id), [
        101,
        102,
        103,
        104,
        105,
      ]);
      expect(controller.state.loadedPage, 3);
      expect(controller.state.hasMore, isFalse);

      final callsBefore = repo.pageCalls;
      await controller.loadNext();
      expect(repo.pageCalls, callsBefore);
      expect(repo.requests.every((r) => r['categoryId'] == 6), isTrue);
      controller.dispose();
    });

    test('pagination failure keeps data and retries the failed page', () async {
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) async {
          if (call == 1) {
            return _pageOf(
              [_product(101), _product(102)],
              page: 1,
              size: size,
              total: 4,
            );
          }
          if (call == 2) {
            throw const ApiException(ApiErrorType.network, '网络连接失败');
          }
          return _pageOf(
            [_product(103), _product(104)],
            page: 2,
            size: size,
            total: 4,
          );
        },
      );
      final controller = ProductBrowseController(
        repository: repo,
        filter: const ProductFilter(section: 'special'),
        pageSize: 2,
      );
      await controller.loadInitial();
      await controller.loadNext();
      expect(controller.state.items.map((p) => p.id), [101, 102]);
      expect(controller.state.loadedPage, 1);
      expect(controller.state.paginationError, isA<ApiException>());

      await controller.retryPagination();
      expect(controller.state.paginationError, isNull);
      expect(controller.state.loadedPage, 2);
      expect(controller.state.items.map((p) => p.id), [101, 102, 103, 104]);
      expect(repo.requests.last['page'], 2);
      controller.dispose();
    });

    test('rapid filter switch ignores stale page1 response', () async {
      final first = Completer<PageResult<Product>>();
      final second = Completer<PageResult<Product>>();
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) {
          return call == 1 ? first.future : second.future;
        },
      );
      final controller = ProductBrowseController(
        repository: repo,
        filter: const ProductFilter(query: '笔记本'),
      );
      final firstLoad = controller.loadInitial();
      expect(repo.requests.single['query'], '笔记本');

      final secondLoad = controller.applyFilter(
        const ProductFilter(query: '笔'),
      );
      expect(repo.requests.last['query'], '笔');
      expect(repo.requests.last['page'], 1);

      second.complete(
        _pageOf([_product(102, name: '按动中性笔', minPriceCent: 150)]),
      );
      await secondLoad;
      expect(controller.state.items.single.id, 102);

      first.complete(_pageOf([_product(101)]));
      await firstLoad;
      expect(controller.state.items.single.id, 102);
      expect(controller.filter.query, '笔');
      controller.dispose();
    });
  });

  group('CategoryPage', () {
    testWidgets('shows sidebar, honors selected category and switches filter', (
      tester,
    ) async {
      await _setViewport(tester);
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) async {
          final items = categoryId == 6
              ? [_product(101), _product(102)]
              : [_product(107, name: '真无线蓝牙耳机', minPriceCent: 12900)];
          return _pageOf(items, total: items.length);
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: CategoryPage(
              selectedCategoryId: 6,
              homeRepository: _FakeHomeRepository(),
              productRepository: repo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('category-sidebar')), findsOneWidget);
      expect(find.byKey(const Key('category-side-selected-6')), findsOneWidget);
      expect(repo.requests.first['categoryId'], 6);
      expect(repo.requests.first['page'], 1);
      expect(
        find.byKey(const Key('category-products-product-101')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('category-products-product-102')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('category-side-item-1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('category-side-selected-1')), findsOneWidget);
      expect(repo.requests.last['categoryId'], 1);
      expect(repo.requests.last['page'], 1);
      expect(
        find.byKey(const Key('category-products-product-107')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('category-products-product-101')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('rapid category switching only shows latest category result', (
      tester,
    ) async {
      await _setViewport(tester);
      final category6 = Completer<PageResult<Product>>();
      final category1 = Completer<PageResult<Product>>();
      final category2 = Completer<PageResult<Product>>();
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) {
          return switch (categoryId) {
            6 => category6.future,
            1 => category1.future,
            _ => category2.future,
          };
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: CategoryPage(
              selectedCategoryId: 6,
              homeRepository: _FakeHomeRepository(),
              productRepository: repo,
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('category-side-item-1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('category-side-item-2')));
      await tester.pump();
      expect(find.byKey(const Key('category-side-selected-2')), findsOneWidget);

      category2.complete(_pageOf([_product(113, name: '纯棉圆领 T 恤')]));
      await tester.pump();
      expect(
        find.byKey(const Key('category-products-product-113')),
        findsOneWidget,
      );

      category1.complete(_pageOf([_product(107, name: '真无线蓝牙耳机')]));
      category6.complete(_pageOf([_product(101)]));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('category-products-product-113')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('category-products-product-107')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('category-products-product-101')),
        findsNothing,
      );
      expect(find.byKey(const Key('category-side-selected-2')), findsOneWidget);
    });

    testWidgets('handles error retry and empty states', (tester) async {
      await _setViewport(tester);
      var fail = true;
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) async {
          if (fail) {
            fail = false;
            throw const ApiException(ApiErrorType.network, '网络连接失败');
          }
          return _pageOf(const []);
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: CategoryPage(
              selectedCategoryId: 6,
              homeRepository: _FakeHomeRepository(),
              productRepository: repo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('category-products-error')), findsOneWidget);
      await tester.tap(find.byKey(const Key('category-products-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('category-products-empty')), findsOneWidget);
      expect(find.text('该分类暂无商品'), findsOneWidget);
    });
  });

  group('MainShell category integration', () {
    testWidgets('home category click selects that category in category tab', (
      tester,
    ) async {
      await _setViewport(tester);
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) async {
          final items = categoryId == 6
              ? [_product(101)]
              : [_product(107, name: '真无线蓝牙耳机', minPriceCent: 12900)];
          return _pageOf(items, total: items.length);
        },
      );
      await _pumpApp(tester, productRepository: repo);

      await tester.tap(find.byKey(const Key('category-item-6')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
      expect(find.byType(CategoryPage), findsOneWidget);
      expect(find.byKey(const Key('category-side-selected-6')), findsOneWidget);
      expect(repo.requests.last['categoryId'], 6);
      expect(
        find.byKey(const Key('category-products-product-101')),
        findsOneWidget,
      );
    });

    testWidgets(
      'home category click re-selects after category switched and returned home',
      (tester) async {
        await _setViewport(tester);
        final repo = _FakeProductRepository(
          onFetchPage: (call, page, size, section, query, categoryId) async {
            final items = categoryId == 6
                ? [_product(101)]
                : [_product(107, name: '真无线蓝牙耳机', minPriceCent: 12900)];
            return _pageOf(items, total: items.length);
          },
        );
        await _pumpApp(tester, productRepository: repo);

        await tester.tap(find.byKey(const Key('category-item-6')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('category-side-selected-6')),
          findsOneWidget,
        );
        expect(repo.requests.last['categoryId'], 6);
        expect(
          find.byKey(const Key('category-products-product-101')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('category-side-item-1')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('category-side-selected-1')),
          findsOneWidget,
        );
        expect(repo.requests.last['categoryId'], 1);
        expect(
          find.byKey(const Key('category-products-product-107')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('tab-home')));
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);

        await tester.tap(find.byKey(const Key('category-item-6')));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          1,
        );
        expect(
          find.byKey(const Key('category-side-selected-6')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('category-side-selected-1')), findsNothing);
        expect(repo.requests.last['categoryId'], 6);
        expect(
          find.byKey(const Key('category-products-product-101')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('category-products-product-107')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'switching bottom tabs preserves category state without refetching',
      (tester) async {
        await _setViewport(tester);
        final repo = _FakeProductRepository(
          onFetchPage: (call, page, size, section, query, categoryId) async {
            final items = categoryId == 6
                ? [_product(101)]
                : [_product(107, name: '真无线蓝牙耳机', minPriceCent: 12900)];
            return _pageOf(items, total: items.length);
          },
        );
        await _pumpApp(tester, productRepository: repo);

        await tester.tap(find.byKey(const Key('category-item-6')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('category-side-item-1')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('category-side-selected-1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('category-products-product-107')),
          findsOneWidget,
        );
        final pageCallsAfterSwitch = repo.pageCalls;

        await tester.tap(find.byKey(const Key('tab-home')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('tab-category')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('category-side-selected-1')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('category-side-selected-6')), findsNothing);
        expect(
          find.byKey(const Key('category-products-product-107')),
          findsOneWidget,
        );
        expect(repo.pageCalls, pageCallsAfterSwitch);
      },
    );
  });

  group('SearchPage', () {
    testWidgets('searches keyword, opens detail, returns preserving state', (
      tester,
    ) async {
      await _setViewport(tester);
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) async {
          if (query == '笔记本') {
            return _pageOf([_product(101)]);
          }
          return _pageOf(const []);
        },
      );
      await _pumpApp(tester, productRepository: repo);
      _navigator(tester).pushNamed(AppRoutes.search);
      await tester.pumpAndSettle();

      expect(find.text('输入关键词开始搜索'), findsOneWidget);
      expect(repo.pageCalls, 1);

      await tester.enterText(find.byKey(const Key('search-input')), ' 笔记本 ');
      await tester.tap(find.byKey(const Key('search-submit')));
      await tester.pumpAndSettle();

      expect(repo.requests.last['query'], '笔记本');
      expect(repo.requests.last['page'], 1);
      expect(find.byKey(const Key('search-product-101')), findsOneWidget);
      expect(find.text('横线笔记本'), findsOneWidget);
      expect(find.text('¥3.50'), findsOneWidget);

      final callsBeforeDetail = repo.pageCalls;
      await tester.tap(find.byKey(const Key('search-product-101')));
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailPage), findsOneWidget);
      expect(find.byKey(const Key('detail-name')), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SearchPage), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('search-input')))
            .controller!
            .text,
        '笔记本',
      );
      expect(find.byKey(const Key('search-product-101')), findsOneWidget);
      expect(repo.pageCalls, callsBeforeDetail);
    });

    testWidgets('keyboard submit, no match, keyword change and clear', (
      tester,
    ) async {
      await _setViewport(tester);
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) async {
          if (query == '笔记本') return _pageOf([_product(101)]);
          if (query == '耳机') {
            return _pageOf([
              _product(107, name: '真无线蓝牙耳机', minPriceCent: 12900),
            ]);
          }
          return _pageOf(const []);
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SearchPage(productRepository: repo),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('search-input')), '不存在');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('search-empty')), findsOneWidget);
      expect(find.text('未找到相关商品'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('search-input')), '笔记本');
      await tester.tap(find.byKey(const Key('search-submit')));
      await tester.pumpAndSettle();
      expect(repo.requests.last['query'], '笔记本');
      expect(repo.requests.last['page'], 1);
      expect(find.byKey(const Key('search-product-101')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('search-input')), '耳机');
      await tester.tap(find.byKey(const Key('search-submit')));
      await tester.pumpAndSettle();
      expect(repo.requests.last['query'], '耳机');
      expect(repo.requests.last['page'], 1);
      expect(find.byKey(const Key('search-product-107')), findsOneWidget);
      expect(find.byKey(const Key('search-product-101')), findsNothing);

      await tester.tap(find.byKey(const Key('search-clear')));
      await tester.pumpAndSettle();
      expect(find.text('输入关键词开始搜索'), findsOneWidget);
      expect(find.byKey(const Key('search-products')), findsNothing);
    });

    testWidgets('loads next page when scrolling near bottom', (tester) async {
      await _setViewport(tester);
      final all = List<Product>.generate(12, (index) => _product(101 + index));
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) async {
          final start = (page - 1) * size;
          final end = (start + size) > all.length ? all.length : start + size;
          return _pageOf(
            all.sublist(start, end),
            page: page,
            total: all.length,
          );
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SearchPage(keyword: '商品', productRepository: repo),
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.requests.first['page'], 1);
      expect(find.byKey(const Key('search-product-101')), findsOneWidget);

      await tester.drag(
        find.byKey(const Key('search-scroll')),
        const Offset(0, -1800),
      );
      await tester.pumpAndSettle();

      expect(repo.requests.last['page'], 2);
      expect(find.byKey(const Key('search-product-112')), findsOneWidget);
      await tester.drag(
        find.byKey(const Key('search-scroll')),
        const Offset(0, -1800),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('search-pagination-end')), findsOneWidget);
    });
  });

  group('SectionPage', () {
    testWidgets(
      'resolves section id to code and never uses id as section code',
      (tester) async {
        await _setViewport(tester);
        final repo = _FakeProductRepository(
          onFetchPage: (call, page, size, section, query, categoryId) async {
            return _pageOf([_product(101)]);
          },
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: SectionPage(
              sectionId: 1,
              homeRepository: _FakeHomeRepository(),
              productRepository: repo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(repo.requests.single['section'], 'special');
        expect(repo.requests.any((r) => r['section'] == '1'), isFalse);
        expect(find.text('特惠推荐'), findsOneWidget);
        expect(find.byKey(const Key('section-product-101')), findsOneWidget);
      },
    );

    testWidgets(
      'unknown section id shows not found without requesting products',
      (tester) async {
        await _setViewport(tester);
        final repo = _FakeProductRepository();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: SectionPage(
              sectionId: 99,
              homeRepository: _FakeHomeRepository(),
              productRepository: repo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('section-not-found')), findsOneWidget);
        expect(repo.pageCalls, 0);
      },
    );

    testWidgets('code-only section loads products and handles error retry', (
      tester,
    ) async {
      await _setViewport(tester);
      var mode = 0;
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) async {
          if (mode == 0) {
            mode = 1;
            throw const ApiException(ApiErrorType.network, '网络连接失败');
          }
          return _pageOf([_product(104, name: '帆布笔袋', minPriceCent: 1800)]);
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SectionPage(
            sectionCode: 'bundle',
            homeRepository: _FakeHomeRepository(),
            productRepository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('section-error')), findsOneWidget);
      expect(repo.requests.single['section'], 'bundle');

      await tester.tap(find.byKey(const Key('section-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('section-product-104')), findsOneWidget);
    });

    testWidgets('code-only section shows empty state when no products', (
      tester,
    ) async {
      await _setViewport(tester);
      final repo = _FakeProductRepository(
        onFetchPage: (call, page, size, section, query, categoryId) async {
          return _pageOf(const []);
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SectionPage(
            sectionCode: 'bundle',
            homeRepository: _FakeHomeRepository(),
            productRepository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('section-empty')), findsOneWidget);
      expect(find.text('该专题暂无商品'), findsOneWidget);
    });
  });

  group('ProductDetailPage', () {
    testWidgets(
      'renders images PageView, name, price, description and skus without buy buttons',
      (tester) async {
        await _setViewport(tester);
        final repo = _FakeProductRepository();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: ProductDetailPage(productId: 101, repository: repo),
          ),
        );
        await tester.pumpAndSettle();

        expect(repo.detailRequests, [101]);
        expect(find.byKey(const Key('detail-image-pageview')), findsOneWidget);
        expect(find.byKey(const Key('detail-name')), findsOneWidget);
        expect(find.text('横线笔记本'), findsOneWidget);
        expect(find.byKey(const Key('detail-price')), findsOneWidget);
        expect(find.text('¥3.50'), findsWidgets);
        expect(find.text('文具办公'), findsOneWidget);
        expect(find.byKey(const Key('detail-stock-status')), findsOneWidget);
        expect(find.byKey(const Key('detail-in-stock')), findsOneWidget);
        expect(find.text('A5 规格横线内页笔记本，纸张顺滑不洇墨，适合课堂笔记与日常记录。'), findsOneWidget);
        expect(find.byKey(const Key('detail-sku-10101')), findsOneWidget);
        expect(find.byKey(const Key('detail-sku-10102')), findsOneWidget);
        expect(find.byKey(const Key('detail-sku-10103')), findsOneWidget);
        expect(find.text('A5 单本'), findsOneWidget);
        expect(find.text('¥4.50'), findsOneWidget);
        expect(find.text('¥9.90'), findsOneWidget);
        expect(find.text('加入购物车'), findsOneWidget);
        expect(find.byKey(const Key('detail-add-cart')), findsOneWidget);
        expect(find.text('立即购买'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('switches detail images via horizontal PageView swipe', (
      tester,
    ) async {
      await _setViewport(tester);
      final repo = _FakeProductRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProductDetailPage(productId: 101, repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('detail-image-indicator-selected-0')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('detail-image-indicator-selected-1')),
        findsNothing,
      );

      await tester.drag(
        find.byKey(const Key('detail-image-pageview')),
        const Offset(-400, 0),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('detail-image-indicator-selected-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('detail-image-indicator-selected-0')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows out-of-stock notice for unavailable stock', (
      tester,
    ) async {
      await _setViewport(tester);
      final repo = _FakeProductRepository(
        onFetchDetail: (call, id) async => _detail101(inStock: false),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProductDetailPage(productId: 101, repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('detail-out-of-stock')), findsOneWidget);
      expect(
        find.byKey(const Key('detail-out-of-stock-notice')),
        findsOneWidget,
      );
      expect(find.text('暂时缺货'), findsOneWidget);
      expect(find.text('该商品暂时缺货'), findsOneWidget);
      expect(find.text('加入购物车'), findsNothing);
    });

    testWidgets('maps not found/off shelf/unavailable errors and retries', (
      tester,
    ) async {
      await _setViewport(tester);
      final cases = <(ApiException, String)>[
        (
          const ApiException(
            ApiErrorType.http,
            '商品不存在',
            statusCode: 404,
            code: 'NOT_FOUND',
          ),
          '商品不存在',
        ),
        (
          const ApiException(
            ApiErrorType.http,
            '商品已下架',
            statusCode: 404,
            code: 'PRODUCT_OFF_SHELF',
          ),
          '商品已下架',
        ),
        (
          const ApiException(
            ApiErrorType.http,
            '商品暂不可售',
            statusCode: 404,
            code: 'PRODUCT_UNAVAILABLE',
          ),
          '商品暂不可售',
        ),
      ];
      for (final entry in cases) {
        final repo = _FakeProductRepository(
          onFetchDetail: (call, id) async {
            if (call == 1) throw entry.$1;
            return _detail101();
          },
        );
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.light,
            home: ProductDetailPage(productId: 101, repository: repo),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('detail-error')), findsOneWidget);
        expect(find.text(entry.$2), findsWidgets);
        expect(find.byKey(const Key('detail-retry')), findsOneWidget);

        await tester.tap(find.byKey(const Key('detail-retry')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('detail-name')), findsOneWidget);
      }
    });
  });

  group('Navigation and state retention', () {
    testWidgets(
      'home recommend product opens detail and back keeps home scroll',
      (tester) async {
        await _setViewport(tester, size: const Size(375, 812));
        final repo = _FakeProductRepository(
          onFetchPage: (call, page, size, section, query, categoryId) async {
            return _pageOf(recommendationProducts(), total: 36, hasMore: true);
          },
        );
        await _pumpApp(tester, productRepository: repo);
        final homeScroll = find.byKey(const Key('home-scroll-view'));
        await tester.scrollUntilVisible(
          find.byKey(const Key('product-card-101')),
          350,
          scrollable: find
              .descendant(of: homeScroll, matching: find.byType(Scrollable))
              .first,
          maxScrolls: 40,
        );
        await tester.pumpAndSettle();
        final scrollable = find
            .descendant(of: homeScroll, matching: find.byType(Scrollable))
            .first;
        final offsetBefore = tester
            .state<ScrollableState>(scrollable)
            .position
            .pixels;
        expect(offsetBefore, greaterThan(0));

        await tester.tap(find.byKey(const Key('product-card-101')));
        await tester.pumpAndSettle();
        expect(find.byType(ProductDetailPage), findsOneWidget);
        expect(find.byKey(const Key('detail-name')), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          0,
        );
        final offsetAfter = tester
            .state<ScrollableState>(scrollable)
            .position
            .pixels;
        expect(offsetAfter, closeTo(offsetBefore, 0.01));
      },
    );

    testWidgets(
      'home section view all opens section page, product detail and returns to state',
      (tester) async {
        await _setViewport(tester, size: const Size(375, 812));
        final repo = _FakeProductRepository(
          onFetchPage: (call, page, size, section, query, categoryId) async {
            if (section == 'special') return _pageOf([_product(101)]);
            return _pageOf(recommendationProducts(), total: 36, hasMore: true);
          },
        );
        await _pumpApp(tester, productRepository: repo);
        final homeScroll = find.byKey(const Key('home-scroll-view'));
        await tester.scrollUntilVisible(
          find.byKey(const Key('section-view-all-special')),
          350,
          scrollable: find
              .descendant(of: homeScroll, matching: find.byType(Scrollable))
              .first,
          maxScrolls: 40,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('section-view-all-special')));
        await tester.pumpAndSettle();
        expect(find.byType(SectionPage), findsOneWidget);
        expect(repo.requests.last['section'], 'special');
        expect(find.byKey(const Key('section-product-101')), findsOneWidget);

        final sectionCalls = repo.pageCalls;
        await tester.tap(find.byKey(const Key('section-product-101')));
        await tester.pumpAndSettle();
        expect(find.byType(ProductDetailPage), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(SectionPage), findsOneWidget);
        expect(find.byKey(const Key('section-product-101')), findsOneWidget);
        expect(find.byKey(const Key('detail-name')), findsNothing);
        expect(repo.pageCalls, sectionCalls);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          0,
        );
      },
    );
  });
}
