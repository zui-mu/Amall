import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:amall/app/app.dart';
import 'package:amall/app/theme.dart';
import 'package:amall/core/api_client.dart';
import 'package:amall/core/api_exception.dart';
import 'package:amall/core/page_result.dart';
import 'package:amall/features/catalog/product.dart';
import 'package:amall/features/catalog/product_repository.dart';
import 'package:amall/features/catalog/products_page.dart';
import 'package:amall/features/home/home_repository.dart';
import 'package:amall/features/home/models/banner_item.dart';
import 'package:amall/features/home/models/category_item.dart';
import 'package:amall/features/home/models/home_section.dart';
import 'package:amall/shared/price_formatter.dart';
import 'package:amall/shared/product_card.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class _EmptyHomeRepository implements HomeRepository {
  @override
  Future<List<BannerItem>> fetchBanners() async => const [];

  @override
  Future<List<CategoryItem>> fetchCategories() async => const [];

  @override
  Future<List<HomeSection>> fetchSections() async => const [];
}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.onFetch);

  final Future<ResponseBody> Function(RequestOptions options) onFetch;
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    lastOptions = options;
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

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

class _FakeProductRepository implements ProductRepository {
  _FakeProductRepository(this.onFetch);

  final Future<PageResult<Product>> Function(
    int callCount,
    int page,
    int size,
    String? section,
  )
  onFetch;
  int callCount = 0;
  final List<Map<String, Object?>> requests = [];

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
    callCount++;
    requests.add({'page': page, 'size': size, 'section': section});
    return onFetch(callCount, page, size, section);
  }

  @override
  Future<ProductDetail> fetchDetail(int id) async {
    return ProductDetail(
      id: id,
      categoryId: 6,
      categoryName: '文具办公',
      name: id == 101 ? '横线笔记本' : '商品 $id',
      description: '商品描述',
      coverUrl: '',
      images: const <String>[],
      minPriceCent: 350,
      inStock: true,
      skus: const <ProductSku>[],
    );
  }
}

ResponseBody _jsonResponse(Object body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

DioApiClient _apiClientWith(_FakeHttpClientAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  return DioApiClient(dio: dio, serverBaseUrl: 'http://example.test');
}

List<Product> _sampleProducts({int count = 10}) {
  return List<Product>.generate(count, (index) {
    final id = 101 + index;
    return Product(
      id: id,
      name: index == 0 ? '横线笔记本' : '商品 $id',
      minPriceCent: index == 0 ? 350 : 1000 + index * 100,
      coverUrl: '',
      inStock: true,
    );
  });
}

PageResult<Product> _pageOf(
  List<Product> items, {
  int page = 1,
  int size = 10,
  int total = 36,
  bool hasMore = true,
}) {
  return PageResult<Product>(
    items: items,
    page: page,
    size: size,
    total: total,
    hasMore: hasMore,
  );
}

Widget _wrapCard(Product product, {double width = 180, double height = 300}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          height: height,
          child: ProductCard(product: product),
        ),
      ),
    ),
  );
}

void main() {
  group('Product.fromJson', () {
    test('parses valid product json', () {
      final product = Product.fromJson({
        'id': 101,
        'name': '横线笔记本',
        'minPriceCent': 350,
        'coverUrl': '/images/products/101-1.png',
        'inStock': true,
      });

      expect(product.id, 101);
      expect(product.name, '横线笔记本');
      expect(product.minPriceCent, 350);
      expect(product.coverUrl, '/images/products/101-1.png');
      expect(product.inStock, isTrue);
    });

    test('rejects invalid price type with diagnostic exception', () {
      expect(
        () => Product.fromJson({
          'id': 101,
          'name': '横线笔记本',
          'minPriceCent': '350',
          'coverUrl': '/images/products/101-1.png',
          'inStock': true,
        }),
        throwsA(
          isA<ApiException>()
              .having(
                (ApiException error) => error.type,
                'type',
                ApiErrorType.parsing,
              )
              .having(
                (ApiException error) => error.message,
                'message',
                contains('minPriceCent'),
              )
              .having(
                (ApiException error) => error.message,
                'message',
                contains('String'),
              ),
        ),
      );
      expect(
        () => Product.fromJson({
          'id': 101,
          'name': '横线笔记本',
          'minPriceCent': 350.5,
          'coverUrl': '/images/products/101-1.png',
          'inStock': true,
        }),
        throwsA(isA<ApiException>()),
      );
    });

    test('allows missing or blank cover image for placeholder handling', () {
      final missing = Product.fromJson({
        'id': 101,
        'name': '横线笔记本',
        'minPriceCent': 350,
        'inStock': true,
      });
      final blank = Product.fromJson({
        'id': 101,
        'name': '横线笔记本',
        'minPriceCent': 350,
        'coverUrl': '   ',
        'inStock': true,
      });

      expect(missing.coverUrl, '');
      expect(blank.coverUrl, '');
    });

    test('rejects invalid name and inStock types', () {
      expect(
        () => Product.fromJson({
          'id': 101,
          'name': 123,
          'minPriceCent': 350,
          'coverUrl': '',
          'inStock': true,
        }),
        throwsA(isA<ApiException>()),
      );
      expect(
        () => Product.fromJson({
          'id': 101,
          'name': '横线笔记本',
          'minPriceCent': 350,
          'coverUrl': '',
          'inStock': 'true',
        }),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('PageResult.fromJson', () {
    test('parses generic page result', () {
      final result = PageResult.fromJson({
        'items': [
          {
            'id': 101,
            'name': '横线笔记本',
            'minPriceCent': 350,
            'coverUrl': '/images/products/101-1.png',
            'inStock': true,
          },
        ],
        'page': 1,
        'size': 10,
        'total': 36,
        'hasMore': true,
      }, Product.fromJson);

      expect(result.items, hasLength(1));
      expect(result.items.single.name, '横线笔记本');
      expect(result.page, 1);
      expect(result.size, 10);
      expect(result.total, 36);
      expect(result.hasMore, isTrue);
    });

    test('parses empty items array', () {
      final result = PageResult.fromJson({
        'items': <Object>[],
        'page': 5,
        'size': 10,
        'total': 36,
        'hasMore': false,
      }, Product.fromJson);

      expect(result.items, isEmpty);
      expect(result.hasMore, isFalse);
    });

    test('rejects invalid pagination field types', () {
      expect(
        () => PageResult.fromJson({
          'items': <Object>[],
          'page': '1',
          'size': 10,
          'total': 36,
          'hasMore': false,
        }, Product.fromJson),
        throwsA(isA<ApiException>()),
      );
      expect(
        () => PageResult.fromJson({
          'items': <Object>[],
          'page': 1,
          'size': 10,
          'total': 36,
          'hasMore': 'false',
        }, Product.fromJson),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('ProductRepository and ApiClient', () {
    test('repository passes page, size and section parameters', () async {
      final apiClient = _FakeApiClient((path, query) async {
        return {
          'items': [
            {
              'id': 101,
              'name': '横线笔记本',
              'minPriceCent': 350,
              'coverUrl': '/images/products/101-1.png',
              'inStock': true,
            },
          ],
          'page': 2,
          'size': 5,
          'total': 7,
          'hasMore': true,
        };
      });
      final repository = DioProductRepository(apiClient);

      final page = await repository.fetchPage(
        page: 2,
        size: 5,
        section: 'recommend',
      );

      expect(apiClient.lastPath, '/products');
      expect(apiClient.lastQuery, {
        'page': 2,
        'size': 5,
        'section': 'recommend',
      });
      expect(page.page, 2);
      expect(page.size, 5);
      expect(page.total, 7);
      expect(page.items.single.id, 101);
    });

    test('repository defaults without section', () async {
      final apiClient = _FakeApiClient((path, query) async {
        return {
          'items': <Object>[],
          'page': 1,
          'size': 10,
          'total': 0,
          'hasMore': false,
        };
      });
      final repository = DioProductRepository(apiClient);

      await repository.fetchPage();

      expect(apiClient.lastPath, '/products');
      expect(apiClient.lastQuery, {'page': 1, 'size': 10});
    });

    test('maps receive timeout to timeout ApiException', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        );
      });
      final client = _apiClientWith(adapter);

      await expectLater(
        client.getData('/products'),
        throwsA(
          isA<ApiException>().having(
            (ApiException error) => error.type,
            'type',
            ApiErrorType.timeout,
          ),
        ),
      );
    });

    test('maps HTTP error with envelope to http ApiException', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse({
          'code': 'INTERNAL_ERROR',
          'message': '服务器内部错误',
          'data': null,
        }, statusCode: 500);
      });
      final client = _apiClientWith(adapter);

      await expectLater(
        client.getData('/products'),
        throwsA(
          isA<ApiException>()
              .having(
                (ApiException error) => error.type,
                'type',
                ApiErrorType.http,
              )
              .having(
                (ApiException error) => error.statusCode,
                'statusCode',
                500,
              )
              .having(
                (ApiException error) => error.code,
                'code',
                'INTERNAL_ERROR',
              )
              .having(
                (ApiException error) => error.message,
                'message',
                '服务器内部错误',
              ),
        ),
      );
    });

    test('maps HTTP 200 non-OK envelope to business ApiException', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse({
          'code': 'PRICE_CHANGED',
          'message': '价格已变化',
          'data': null,
        });
      });
      final client = _apiClientWith(adapter);

      await expectLater(
        client.getData('/products'),
        throwsA(
          isA<ApiException>()
              .having(
                (ApiException error) => error.type,
                'type',
                ApiErrorType.business,
              )
              .having(
                (ApiException error) => error.code,
                'code',
                'PRICE_CHANGED',
              )
              .having(
                (ApiException error) => error.message,
                'message',
                '价格已变化',
              ),
        ),
      );
    });

    test('maps malformed JSON response to parsing ApiException', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          '<html>not json</html>',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final client = _apiClientWith(adapter);

      await expectLater(
        client.getData('/products'),
        throwsA(
          isA<ApiException>().having(
            (ApiException error) => error.type,
            'type',
            ApiErrorType.parsing,
          ),
        ),
      );
    });

    test('builds API URL under /api/v1 and sends query parameters', () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse({
          'code': 'OK',
          'message': '查询成功',
          'data': {'ok': true},
        });
      });
      final client = _apiClientWith(adapter);

      final data = await client.getData(
        '/products',
        queryParameters: {'page': 1, 'size': 10},
      );

      expect(data, {'ok': true});
      expect(
        adapter.lastOptions!.uri.toString(),
        'http://example.test/api/v1/products?page=1&size=10',
      );
    });

    test('relative image url resolves against server root, not /api/v1', () {
      expect(
        resolveResourceUrl(
          '/images/products/101-1.png',
          serverBaseUrl: 'http://localhost:8080',
        ),
        'http://localhost:8080/images/products/101-1.png',
      );
      expect(
        resolveResourceUrl(
          '/images/products/101-1.png',
          serverBaseUrl: 'http://localhost:8080/',
        ),
        'http://localhost:8080/images/products/101-1.png',
      );
      expect(
        resolveResourceUrl('/images/products/101-1.png', serverBaseUrl: ''),
        '/images/products/101-1.png',
      );
      expect(
        resolveResourceUrl('images/products/101-1.png', serverBaseUrl: ''),
        '/images/products/101-1.png',
      );
      expect(
        resolveResourceUrl(
          'https://cdn.example.test/a.png',
          serverBaseUrl: 'http://localhost:8080',
        ),
        'https://cdn.example.test/a.png',
      );
      expect(
        resolveResourceUrl('', serverBaseUrl: 'http://localhost:8080'),
        '',
      );
      expect(
        resolveResourceUrl(null, serverBaseUrl: 'http://localhost:8080'),
        '',
      );
    });
  });

  group('formatPrice', () {
    test('formats 0 cents', () {
      expect(formatPrice(0), '¥0.00');
    });

    test('formats 1 cent', () {
      expect(formatPrice(1), '¥0.01');
    });

    test('formats 350 cents', () {
      expect(formatPrice(350), '¥3.50');
    });

    test('formats 1050 cents', () {
      expect(formatPrice(1050), '¥10.50');
    });

    test('supports custom symbol', () {
      expect(formatPrice(350, r'$'), r'$3.50');
    });
  });

  group('ProductCard', () {
    testWidgets('shows name, price and in-stock badge', (tester) async {
      const product = Product(
        id: 101,
        name: '横线笔记本',
        minPriceCent: 350,
        coverUrl: '',
        inStock: true,
      );

      await tester.pumpWidget(_wrapCard(product));

      expect(find.text('横线笔记本'), findsOneWidget);
      expect(find.text('¥3.50'), findsOneWidget);
      expect(find.text('有货'), findsOneWidget);
      expect(
        find.byKey(const Key('product-image-placeholder-101')),
        findsOneWidget,
      );
    });

    testWidgets('shows sold-out state for out-of-stock product', (
      tester,
    ) async {
      const product = Product(
        id: 102,
        name: '按动中性笔',
        minPriceCent: 150,
        coverUrl: '',
        inStock: false,
      );

      await tester.pumpWidget(_wrapCard(product));

      expect(find.text('售罄'), findsOneWidget);
      expect(find.text('¥1.50'), findsOneWidget);
      expect(find.text('有货'), findsNothing);
    });

    testWidgets('shows placeholder when network image fails to load', (
      tester,
    ) async {
      const product = Product(
        id: 103,
        name: '活页文件夹',
        minPriceCent: 1200,
        coverUrl: '/images/products/not-found.png',
        inStock: true,
      );

      await tester.pumpWidget(_wrapCard(product));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.byKey(const Key('product-image-placeholder-103')),
        findsOneWidget,
      );
    });

    testWidgets('truncates long name without layout overflow', (tester) async {
      const longName = '这是一款名称非常非常长的商品用于验证在窄屏幕下能够合理截断而不产生布局溢出';
      const product = Product(
        id: 104,
        name: longName,
        minPriceCent: 199900,
        coverUrl: '',
        inStock: true,
      );

      await tester.pumpWidget(_wrapCard(product, width: 140, height: 280));

      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(find.text(longName));
      expect(text.maxLines, 2);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(find.text('¥1999.00'), findsOneWidget);
    });
  });

  group('ProductsPage', () {
    testWidgets('loads real repository page, shows loading and data', (
      tester,
    ) async {
      final completer = Completer<PageResult<Product>>();
      final repository = _FakeProductRepository((call, page, size, section) {
        return completer.future;
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProductsPage(repository: repository),
        ),
      );

      expect(find.byKey(const Key('products-loading')), findsOneWidget);
      expect(repository.callCount, 1);
      expect(repository.requests.single, {
        'page': 1,
        'size': 10,
        'section': 'recommend',
      });

      completer.complete(_pageOf(_sampleProducts()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('products-loading')), findsNothing);
      expect(find.byKey(const Key('product-card-101')), findsOneWidget);
      expect(find.text('横线笔记本'), findsOneWidget);
      expect(find.text('¥3.50'), findsOneWidget);
      expect(find.byKey(const Key('products-total')), findsOneWidget);
      expect(find.text('共 36 件商品'), findsOneWidget);
      expect(find.byKey(const Key('products-has-more')), findsOneWidget);
    });

    testWidgets('shows empty state when repository returns no items', (
      tester,
    ) async {
      final repository = _FakeProductRepository((
        call,
        page,
        size,
        section,
      ) async {
        return _pageOf([], total: 0, hasMore: false);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProductsPage(repository: repository),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('暂无商品'), findsOneWidget);
      expect(find.byKey(const Key('products-retry')), findsOneWidget);
    });

    testWidgets('shows error state and retries on tap', (tester) async {
      final repository = _FakeProductRepository((
        call,
        page,
        size,
        section,
      ) async {
        if (call == 1) {
          throw const ApiException(ApiErrorType.network, '网络连接失败');
        }
        return _pageOf(_sampleProducts());
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProductsPage(repository: repository),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('商品加载失败'), findsOneWidget);
      expect(find.byKey(const Key('products-retry')), findsOneWidget);

      await tester.tap(find.byKey(const Key('products-retry')));
      await tester.pumpAndSettle();

      expect(repository.callCount, 2);
      expect(find.text('商品加载失败'), findsNothing);
      expect(find.byKey(const Key('product-card-101')), findsOneWidget);
    });

    testWidgets('ordinary rebuild does not trigger duplicate requests', (
      tester,
    ) async {
      final repository = _FakeProductRepository((
        call,
        page,
        size,
        section,
      ) async {
        return _pageOf(_sampleProducts());
      });

      Widget buildApp() {
        return MaterialApp(
          theme: AppTheme.light,
          home: ProductsPage(repository: repository),
        );
      }

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      expect(repository.callCount, 1);

      await tester.pumpWidget(buildApp());
      await tester.pump();
      expect(repository.callCount, 1);

      await tester.pumpWidget(buildApp());
      await tester.pump();
      expect(repository.callCount, 1);
    });

    testWidgets('ignores async result after widget is disposed', (
      tester,
    ) async {
      final completer = Completer<PageResult<Product>>();
      final repository = _FakeProductRepository((call, page, size, section) {
        return completer.future;
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ProductsPage(repository: repository),
        ),
      );
      expect(repository.callCount, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      completer.complete(_pageOf(_sampleProducts()));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('renders grid without overflow on narrow and wide screens', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final size in [const Size(320, 640), const Size(1200, 800)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        final repository = _FakeProductRepository((
          call,
          page,
          size,
          section,
        ) async {
          return _pageOf(_sampleProducts());
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: ProductsPage(repository: repository),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('product-card-101')), findsOneWidget);
      }
    });

    testWidgets(
      'AmallApp retains app name and theme with injected repository',
      (tester) async {
        final repository = _FakeProductRepository((
          call,
          page,
          size,
          section,
        ) async {
          return _pageOf(_sampleProducts());
        });

        await tester.pumpWidget(
          AmallApp(
            productRepository: repository,
            homeRepository: _EmptyHomeRepository(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MaterialApp), findsOneWidget);
        expect(find.byType(Scaffold), findsOneWidget);
        expect(find.text('拾光优选'), findsOneWidget);
        final scrollable = find
            .descendant(
              of: find.byKey(const Key('home-scroll-view')),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byKey(const Key('product-card-101')),
          400,
          scrollable: scrollable,
          maxScrolls: 30,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('product-card-101')), findsOneWidget);
      },
    );
  });
}
