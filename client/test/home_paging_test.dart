import 'dart:async';

import 'package:amall/core/api_exception.dart';
import 'package:amall/app/app.dart';
import 'package:amall/app/theme.dart';
import 'package:amall/core/page_result.dart';
import 'package:amall/features/catalog/product.dart';
import 'package:amall/features/catalog/product_repository.dart';
import 'package:amall/features/home/home_controller.dart';
import 'package:amall/features/home/home_page.dart';
import 'package:amall/features/home/home_repository.dart';
import 'package:amall/features/home/models/banner_item.dart';
import 'package:amall/features/home/models/category_item.dart';
import 'package:amall/features/home/models/home_section.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'support/home_test_data.dart';

List<Product> _products36() {
  return List<Product>.generate(36, (index) {
    final id = 101 + index;
    return Product(
      id: id,
      name: id == 101 ? '横线笔记本' : '商品 $id',
      minPriceCent: id == 101 ? 350 : 1000 + index * 100,
      coverUrl: '',
      inStock: true,
    );
  }, growable: false);
}

List<Product> _productsWithIds(List<int> ids) {
  return ids
      .map(
        (id) => Product(
          id: id,
          name: id == 101 ? '横线笔记本' : '商品 $id',
          minPriceCent: id == 101 ? 350 : 1000 + id,
          coverUrl: '',
          inStock: true,
        ),
      )
      .toList(growable: false);
}

PageResult<Product> _pageOf(
  int page, {
  List<Product>? source,
  int total = 36,
  bool? hasMore,
}) {
  final all = source ?? _products36();
  final start = (page - 1) * 10;
  final items = start >= all.length
      ? const <Product>[]
      : all.skip(start).take(10).toList(growable: false);
  return PageResult<Product>(
    items: items,
    page: page,
    size: 10,
    total: total,
    hasMore: hasMore ?? (start + items.length < total),
  );
}

PageResult<Product> _customPage(
  List<Product> items, {
  int page = 1,
  int total = 36,
  bool hasMore = true,
}) {
  return PageResult<Product>(
    items: items,
    page: page,
    size: 10,
    total: total,
    hasMore: hasMore,
  );
}

class _PagingHomeRepository implements HomeRepository {
  _PagingHomeRepository({
    this.banners,
    this.categories,
    this.sections,
    this.onBanners,
  });

  final List<BannerItem>? banners;
  final List<CategoryItem>? categories;
  final List<HomeSection>? sections;
  Future<List<BannerItem>> Function(int call)? onBanners;

  int bannersCalls = 0;
  int categoriesCalls = 0;
  int sectionsCalls = 0;

  @override
  Future<List<BannerItem>> fetchBanners() {
    bannersCalls++;
    return onBanners?.call(bannersCalls) ??
        Future.value(banners ?? fixtureBanners());
  }

  @override
  Future<List<CategoryItem>> fetchCategories() {
    categoriesCalls++;
    return Future.value(categories ?? fixtureCategories());
  }

  @override
  Future<List<HomeSection>> fetchSections() {
    sectionsCalls++;
    return Future.value(sections ?? fixtureSections());
  }
}

class _PagingProductRepository implements ProductRepository {
  _PagingProductRepository({
    this.onFetch,
    List<Product>? source,
    this.total = 36,
  }) : source = source ?? _products36();

  final Future<PageResult<Product>> Function(
    int call,
    int page,
    int size,
    String? section,
  )?
  onFetch;
  final List<Product> source;
  final int total;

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
    if (onFetch != null) {
      return onFetch!(callCount, page, size, section);
    }
    return Future.value(_pageOf(page, source: source, total: total));
  }

  @override
  Future<ProductDetail> fetchDetail(int id) async {
    throw UnimplementedError('not used');
  }
}

void main() {
  group('HomeController 推荐分页', () {
    test('首次 refresh 仅请求第1页与四组接口', () async {
      final homeRepo = _PagingHomeRepository();
      final productRepo = _PagingProductRepository();
      final controller = HomeController(
        homeRepository: homeRepo,
        productRepository: productRepo,
      );

      await controller.refresh();
      expect(homeRepo.bannersCalls, 1);
      expect(homeRepo.categoriesCalls, 1);
      expect(homeRepo.sectionsCalls, 1);
      expect(productRepo.callCount, 1);
      expect(productRepo.requests.single, {
        'page': 1,
        'size': 10,
        'section': 'recommend',
      });
      final state = controller.recommendationState;
      expect(state.loadedPage, 1);
      expect(state.pageSize, 10);
      expect(state.items, hasLength(10));
      expect(state.total, 36);
      expect(state.hasMore, isTrue);
      expect(state.isLoading, isFalse);
      expect(state.isRefreshing, isFalse);
      expect(state.hasLoadedOnce, isTrue);
      expect(controller.recommendations.isSuccess, isTrue);
      expect(controller.recommendations.data!.items, hasLength(10));
      controller.dispose();
    });

    test('36件商品按 10/10/10/6 加载，第4页后不再请求', () async {
      final homeRepo = _PagingHomeRepository();
      final productRepo = _PagingProductRepository();
      final controller = HomeController(
        homeRepository: homeRepo,
        productRepository: productRepo,
      );
      await controller.refresh();

      var loops = 0;
      while (controller.recommendationState.hasMore) {
        expect(loops, lessThan(10), reason: '分页循环必须终止');
        await controller.loadNext();
        loops++;
      }

      final state = controller.recommendationState;
      expect(loops, 3);
      expect(productRepo.requests.map((r) => r['page']).toList(), [1, 2, 3, 4]);
      final ids = state.items.map((p) => p.id).toList();
      expect(ids, hasLength(36));
      expect(ids.toSet(), hasLength(36));
      expect(ids, List<int>.generate(36, (i) => 101 + i));
      expect(state.loadedPage, 4);
      expect(state.total, 36);
      expect(state.hasMore, isFalse);
      expect(controller.recommendations.data!.items, hasLength(36));
      expect(controller.recommendations.data!.page, 4);
      expect(controller.recommendations.data!.hasMore, isFalse);

      await controller.loadNext();
      expect(productRepo.callCount, 4);
      controller.dispose();
    });

    test('连续触发 loadNext 只发送一次有效请求', () async {
      final page2 = Completer<PageResult<Product>>();
      final productRepo = _PagingProductRepository(
        onFetch: (call, page, size, section) {
          if (call == 1) {
            return Future.value(_pageOf(1));
          }
          return page2.future;
        },
      );
      final controller = HomeController(
        homeRepository: _PagingHomeRepository(),
        productRepository: productRepo,
      );
      await controller.refresh();

      final first = controller.loadNext();
      final second = controller.loadNext();
      controller.loadNext();
      expect(controller.recommendationState.isLoading, isTrue);
      expect(productRepo.callCount, 2);
      expect(productRepo.requests.map((r) => r['page']).toList(), [1, 2]);

      page2.complete(_customPage(_productsWithIds([111, 112]), page: 2));
      await first;
      await second;
      expect(controller.recommendationState.isLoading, isFalse);
      expect(controller.recommendationState.loadedPage, 2);
      expect(controller.recommendationState.items, hasLength(12));
      controller.dispose();
    });

    test('第2页失败保留已加载商品，重试仍请求第2页成功后追加', () async {
      final productRepo = _PagingProductRepository(
        onFetch: (call, page, size, section) async {
          if (call == 1) return _pageOf(1);
          if (call == 2) {
            throw const ApiException(ApiErrorType.network, '第2页网络失败');
          }
          return _pageOf(2);
        },
      );
      final controller = HomeController(
        homeRepository: _PagingHomeRepository(),
        productRepository: productRepo,
      );
      await controller.refresh();

      await controller.loadNext();
      var state = controller.recommendationState;
      expect(productRepo.requests.map((r) => r['page']).toList(), [1, 2]);
      expect(state.items, hasLength(10));
      expect(state.loadedPage, 1);
      expect(state.hasMore, isTrue);
      expect(state.isLoading, isFalse);
      expect(state.paginationError, isNotNull);
      expect(controller.recommendations.isSuccess, isTrue);
      expect(controller.recommendations.data!.items, hasLength(10));

      await controller.loadNext();
      state = controller.recommendationState;
      expect(productRepo.requests.map((r) => r['page']).toList(), [1, 2, 2]);
      expect(state.items, hasLength(20));
      expect(state.loadedPage, 2);
      expect(state.paginationError, isNull);
      expect(state.isLoading, isFalse);
      controller.dispose();
    });

    test('重复商品ID按首次出现顺序去重', () async {
      final productRepo = _PagingProductRepository(
        onFetch: (call, page, size, section) async {
          if (call == 1) {
            return _customPage(_productsWithIds([101, 102, 103]));
          }
          return _customPage(
            _productsWithIds([103, 104, 102, 105, 106]),
            page: 2,
            total: 6,
            hasMore: false,
          );
        },
      );
      final controller = HomeController(
        homeRepository: _PagingHomeRepository(),
        productRepository: productRepo,
      );
      await controller.refresh();
      await controller.loadNext();

      final ids = controller.recommendationState.items
          .map((p) => p.id)
          .toList();
      expect(ids, [101, 102, 103, 104, 105, 106]);
      expect(ids.toSet(), hasLength(6));
      expect(controller.recommendationState.hasMore, isFalse);
      controller.dispose();
    });

    test('空列表正确处理且不再请求下一页', () async {
      final productRepo = _PagingProductRepository(
        onFetch: (call, page, size, section) async => const PageResult<Product>(
          items: [],
          page: 1,
          size: 10,
          total: 0,
          hasMore: false,
        ),
      );
      final controller = HomeController(
        homeRepository: _PagingHomeRepository(),
        productRepository: productRepo,
      );
      await controller.refresh();

      final state = controller.recommendationState;
      expect(state.items, isEmpty);
      expect(state.total, 0);
      expect(state.loadedPage, 1);
      expect(state.hasMore, isFalse);
      expect(state.hasLoadedOnce, isTrue);
      expect(state.isLoading, isFalse);
      expect(controller.recommendations.isSuccess, isTrue);
      expect(controller.recommendations.data!.items, isEmpty);

      await controller.loadNext();
      expect(productRepo.callCount, 1);
      controller.dispose();
    });

    test('refresh 重置分页到第1页并重新请求四组接口', () async {
      final homeRepo = _PagingHomeRepository();
      final productRepo = _PagingProductRepository();
      final controller = HomeController(
        homeRepository: homeRepo,
        productRepository: productRepo,
      );
      await controller.refresh();
      await controller.loadNext();
      await controller.loadNext();
      expect(controller.recommendationState.items, hasLength(30));
      expect(controller.recommendationState.loadedPage, 3);
      final previousGeneration =
          controller.recommendationState.requestGeneration;

      final result = await controller.refresh();

      expect(result.allSucceeded, isTrue);
      expect(homeRepo.bannersCalls, 2);
      expect(homeRepo.categoriesCalls, 2);
      expect(homeRepo.sectionsCalls, 2);
      expect(productRepo.requests.map((r) => r['page']).toList(), [1, 2, 3, 1]);
      final state = controller.recommendationState;
      expect(state.loadedPage, 1);
      expect(state.items, hasLength(10));
      expect(state.total, 36);
      expect(state.hasMore, isTrue);
      expect(state.paginationError, isNull);
      expect(state.isRefreshing, isFalse);
      expect(state.isLoading, isFalse);
      expect(state.requestGeneration, greaterThan(previousGeneration));

      await controller.loadNext();
      expect(controller.recommendationState.items, hasLength(20));
      expect(productRepo.requests.last['page'], 2);
      controller.dispose();
    });

    test('刷新期间避免重复触发分页，旧分页晚到不污染新数据且不会清除新加载状态', () async {
      final oldPage2 = Completer<PageResult<Product>>();
      final newRefresh = Completer<PageResult<Product>>();
      final newPage2 = Completer<PageResult<Product>>();
      final productRepo = _PagingProductRepository(
        onFetch: (call, page, size, section) {
          switch (call) {
            case 1:
              return Future.value(_pageOf(1));
            case 2:
              return oldPage2.future;
            case 3:
              return newRefresh.future;
            default:
              return newPage2.future;
          }
        },
      );
      final controller = HomeController(
        homeRepository: _PagingHomeRepository(),
        productRepository: productRepo,
      );
      await controller.refresh();

      final oldLoadNext = controller.loadNext();
      expect(controller.recommendationState.isLoading, isTrue);

      final refreshFuture = controller.refresh();
      expect(controller.recommendationState.isRefreshing, isTrue);
      final blockedLoadNext = controller.loadNext();
      await blockedLoadNext;
      expect(productRepo.callCount, 3);

      newRefresh.complete(
        _customPage(_productsWithIds([201, 202, 203]), total: 36),
      );
      await refreshFuture;
      expect(controller.recommendationState.items.map((p) => p.id), [
        201,
        202,
        203,
      ]);
      expect(controller.recommendationState.loadedPage, 1);
      expect(controller.recommendationState.isLoading, isFalse);

      final newLoad = controller.loadNext();
      expect(controller.recommendationState.isLoading, isTrue);

      oldPage2.complete(_pageOf(2));
      await oldLoadNext;
      expect(controller.recommendationState.isLoading, isTrue);
      expect(controller.recommendationState.items.map((p) => p.id), [
        201,
        202,
        203,
      ]);

      newPage2.complete(
        _customPage(_productsWithIds([204, 205]), page: 2, total: 36),
      );
      await newLoad;
      expect(controller.recommendationState.isLoading, isFalse);
      expect(controller.recommendationState.loadedPage, 2);
      expect(controller.recommendationState.items.map((p) => p.id), [
        201,
        202,
        203,
        204,
        205,
      ]);
      controller.dispose();
    });

    test('连续快速刷新只保留最后一次响应', () async {
      final firstRefreshPage = Completer<PageResult<Product>>();
      final secondRefreshPage = Completer<PageResult<Product>>();
      final productRepo = _PagingProductRepository(
        onFetch: (call, page, size, section) =>
            call == 1 ? firstRefreshPage.future : secondRefreshPage.future,
      );
      final homeRepo = _PagingHomeRepository();
      final controller = HomeController(
        homeRepository: homeRepo,
        productRepository: productRepo,
      );

      final firstRefresh = controller.refresh();
      final secondRefresh = controller.refresh();
      expect(homeRepo.bannersCalls, 2);

      secondRefreshPage.complete(
        _customPage(_productsWithIds([301, 302, 303]), total: 36),
      );
      await secondRefresh;
      expect(controller.recommendationState.items.map((p) => p.id), [
        301,
        302,
        303,
      ]);
      expect(controller.recommendationState.isRefreshing, isFalse);

      firstRefreshPage.complete(
        _customPage(_productsWithIds([401, 402, 403]), total: 36),
      );
      await firstRefresh;
      expect(controller.recommendationState.items.map((p) => p.id), [
        301,
        302,
        303,
      ]);
      expect(controller.recommendationState.loadedPage, 1);
      controller.dispose();
    });

    test('单项失败保留旧数据与其它模块更新，刷新失败后可恢复', () async {
      final homeRepo = _PagingHomeRepository(
        onBanners: (call) async {
          if (call == 2) {
            throw const ApiException(ApiErrorType.network, '轮播刷新失败');
          }
          return fixtureBanners();
        },
      );
      final productRepo = _PagingProductRepository(
        onFetch: (call, page, size, section) async {
          switch (call) {
            case 1:
              return _pageOf(1);
            case 2:
              return _customPage(_productsWithIds([201, 202, 203]));
            case 3:
              throw const ApiException(ApiErrorType.network, '推荐刷新失败');
            default:
              return _customPage(_productsWithIds([301, 302, 303]));
          }
        },
      );
      final controller = HomeController(
        homeRepository: homeRepo,
        productRepository: productRepo,
      );
      await controller.refresh();

      final partial = await controller.refresh();
      expect(partial.bannersSucceeded, isFalse);
      expect(partial.categoriesSucceeded, isTrue);
      expect(partial.sectionsSucceeded, isTrue);
      expect(partial.recommendationsSucceeded, isTrue);
      expect(partial.allSucceeded, isFalse);
      expect(partial.anySucceeded, isTrue);
      final banners = controller.banners.data!;
      expect(banners, hasLength(3));
      expect(controller.categories.isSuccess, isTrue);
      expect(controller.sections.isSuccess, isTrue);
      expect(controller.recommendationState.items.map((p) => p.id), [
        201,
        202,
        203,
      ]);

      final failed = await controller.refresh();
      expect(failed.recommendationsSucceeded, isFalse);
      expect(failed.bannersSucceeded, isTrue);
      expect(failed.anySucceeded, isTrue);
      expect(controller.recommendationState.items.map((p) => p.id), [
        201,
        202,
        203,
      ]);
      expect(controller.recommendationState.loadedPage, 1);
      expect(controller.recommendationState.isRefreshing, isFalse);

      final recovered = await controller.refresh();
      expect(recovered.allSucceeded, isTrue);
      expect(controller.recommendationState.items.map((p) => p.id), [
        301,
        302,
        303,
      ]);
      controller.dispose();
    });

    test('刷新失败保留已有分页数据并可继续加载下一页', () async {
      final productRepo = _PagingProductRepository(
        onFetch: (call, page, size, section) async {
          switch (call) {
            case 1:
              return _pageOf(1);
            case 2:
              return _pageOf(2);
            case 3:
              throw const ApiException(ApiErrorType.network, '刷新失败');
            default:
              return _pageOf(3);
          }
        },
      );
      final controller = HomeController(
        homeRepository: _PagingHomeRepository(),
        productRepository: productRepo,
      );
      await controller.refresh();
      await controller.loadNext();
      expect(controller.recommendationState.loadedPage, 2);
      expect(controller.recommendationState.items, hasLength(20));

      final failed = await controller.refresh();
      expect(failed.recommendationsSucceeded, isFalse);
      var state = controller.recommendationState;
      expect(state.items, hasLength(20));
      expect(state.loadedPage, 2);
      expect(state.hasMore, isTrue);
      expect(state.isRefreshing, isFalse);
      expect(controller.recommendations.isSuccess, isTrue);

      await controller.loadNext();
      state = controller.recommendationState;
      expect(state.loadedPage, 3);
      expect(state.items, hasLength(30));
      expect(productRepo.requests.last['page'], 3);
      controller.dispose();
    });

    test('页面销毁后迟到分页响应不更新状态且不再发起请求', () async {
      final page2 = Completer<PageResult<Product>>();
      final productRepo = _PagingProductRepository(
        onFetch: (call, page, size, section) =>
            call == 1 ? Future.value(_pageOf(1)) : page2.future,
      );
      final controller = HomeController(
        homeRepository: _PagingHomeRepository(),
        productRepository: productRepo,
      );
      await controller.refresh();
      final pending = controller.loadNext();
      expect(productRepo.callCount, 2);
      controller.dispose();

      page2.complete(_pageOf(2));
      await pending;
      expect(controller.recommendationState.items, hasLength(10));
      expect(controller.recommendationState.loadedPage, 1);

      await controller.loadNext();
      expect(productRepo.callCount, 2);
    });
  });

  group('HomePage 分页与刷新界面', () {
    Future<void> pumpHomePage(
      WidgetTester tester, {
      required _PagingHomeRepository homeRepo,
      required _PagingProductRepository productRepo,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: HomePage(
              homeRepository: homeRepo,
              productRepository: productRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    _PagingHomeRepository shortHomeRepo() {
      return _PagingHomeRepository(
        banners: [fixtureBanners().first],
        categories: const [],
        sections: const [],
      );
    }

    final homeScrollable = find
        .descendant(
          of: find.byKey(const Key('home-scroll-view')),
          matching: find.byType(Scrollable),
        )
        .first;

    testWidgets('Web/鼠标刷新入口与自动加载到底', (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final homeRepo = shortHomeRepo();
      final productRepo = _PagingProductRepository();
      await pumpHomePage(tester, homeRepo: homeRepo, productRepo: productRepo);

      expect(productRepo.callCount, 1);
      expect(find.byType(RefreshIndicator), findsOneWidget);
      expect(find.byKey(const Key('home-refresh-message')), findsNothing);

      var drags = 0;
      while (productRepo.callCount < 4 && drags < 20) {
        await tester.drag(
          find.byKey(const Key('home-scroll-view')),
          const Offset(0, -2500),
        );
        await tester.pumpAndSettle();
        drags++;
      }
      expect(drags, lessThan(20));
      expect(productRepo.callCount, 4);
      expect(productRepo.requests.map((r) => r['page']).toList(), [1, 2, 3, 4]);

      await tester.scrollUntilVisible(
        find.byKey(const Key('home-more-end')),
        400,
        scrollable: homeScrollable,
        maxScrolls: 40,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-more-end')), findsOneWidget);
      expect(find.text('已经到底了'), findsOneWidget);
      final grid = tester.widget<SliverGrid>(
        find.byKey(const Key('home-recommend-grid')),
      );
      expect(grid.delegate.estimatedChildCount, 36);
      expect(find.byKey(const Key('product-card-136')), findsOneWidget);

      await tester.drag(
        find.byKey(const Key('home-scroll-view')),
        const Offset(0, -1200),
      );
      await tester.pumpAndSettle();
      expect(productRepo.callCount, 4);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('分页失败底部提示点击重试且保留旧商品', (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final homeRepo = shortHomeRepo();
      final productRepo = _PagingProductRepository(
        onFetch: (call, page, size, section) async {
          if (call == 1) return _pageOf(1);
          if (call == 2) {
            throw const ApiException(ApiErrorType.network, '分页网络异常');
          }
          return _pageOf(page);
        },
      );
      await pumpHomePage(tester, homeRepo: homeRepo, productRepo: productRepo);
      expect(productRepo.callCount, 1);

      await tester.drag(
        find.byKey(const Key('home-scroll-view')),
        const Offset(0, -2500),
      );
      await tester.pumpAndSettle();
      expect(productRepo.callCount, 2);
      expect(find.byKey(const Key('home-more-retry')), findsOneWidget);
      expect(find.text('加载失败，点击重试'), findsOneWidget);
      expect(find.byKey(const Key('product-card-110')), findsOneWidget);

      await tester.tap(find.byKey(const Key('home-more-retry')));
      await tester.pumpAndSettle();
      expect(productRepo.callCount, 3);
      expect(productRepo.requests.map((r) => r['page']).toList(), [1, 2, 2]);
      final grid = tester.widget<SliverGrid>(
        find.byKey(const Key('home-recommend-grid')),
      );
      expect(grid.delegate.estimatedChildCount, 20);
      expect(find.byKey(const Key('home-more-retry')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('刷新按钮重置分页并提示，再次分页正常', (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final homeRepo = shortHomeRepo();
      final productRepo = _PagingProductRepository();
      await pumpHomePage(tester, homeRepo: homeRepo, productRepo: productRepo);
      expect(homeRepo.bannersCalls, 1);
      expect(find.byKey(const Key('home-refresh-message')), findsNothing);

      await tester.drag(
        find.byKey(const Key('home-scroll-view')),
        const Offset(0, -2500),
      );
      await tester.pumpAndSettle();
      expect(productRepo.requests.map((r) => r['page']).toList(), [1, 2]);

      await tester.tap(find.byKey(const Key('home-refresh-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(homeRepo.bannersCalls, 2);
      expect(homeRepo.categoriesCalls, 2);
      expect(homeRepo.sectionsCalls, 2);
      expect(productRepo.requests.map((r) => r['page']).toList(), [1, 2, 1]);
      expect(find.byKey(const Key('home-refresh-message')), findsOneWidget);
      expect(find.text('首页已刷新'), findsOneWidget);
      expect(find.byKey(const Key('home-recommend-grid')), findsOneWidget);
      final grid = tester.widget<SliverGrid>(
        find.byKey(const Key('home-recommend-grid')),
      );
      expect(grid.delegate.estimatedChildCount, 10);

      await tester.drag(
        find.byKey(const Key('home-scroll-view')),
        const Offset(0, -2500),
      );
      await tester.pumpAndSettle();
      expect(productRepo.requests.map((r) => r['page']).toList(), [1, 2, 1, 2]);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('短列表与空列表支持下拉刷新且首次无提示', (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final shortRepo = _PagingProductRepository(
        source: _productsWithIds([101]),
        total: 1,
      );
      final shortHome = shortHomeRepo();
      await pumpHomePage(tester, homeRepo: shortHome, productRepo: shortRepo);
      expect(find.byKey(const Key('home-refresh-message')), findsNothing);
      expect(find.byType(RefreshIndicator), findsOneWidget);
      expect(find.byKey(const Key('home-more-end')), findsOneWidget);
      expect(shortRepo.callCount, 1);

      await tester.drag(
        find.byKey(const Key('home-scroll-view')),
        const Offset(0, 350),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(shortRepo.callCount, 2);
      expect(shortHome.bannersCalls, 2);
      expect(shortHome.categoriesCalls, 2);
      expect(shortHome.sectionsCalls, 2);
      expect(find.byKey(const Key('home-refresh-message')), findsOneWidget);
      expect(find.text('首页已刷新'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      final emptyHome = shortHomeRepo();
      final emptyRepo = _PagingProductRepository(
        source: const <Product>[],
        total: 0,
      );
      await pumpHomePage(tester, homeRepo: emptyHome, productRepo: emptyRepo);
      expect(find.byType(RefreshIndicator), findsWidgets);
      expect(find.byKey(const Key('recommendations-empty')), findsOneWidget);
      expect(emptyRepo.callCount, 1);
      await tester.drag(
        find.byKey(const Key('home-scroll-view')),
        const Offset(0, 350),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(emptyRepo.callCount, 2);
      expect(emptyHome.bannersCalls, 2);
      expect(find.byKey(const Key('home-refresh-message')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('Tab切换保留分页数据与滚动位置', (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final homeRepo = shortHomeRepo();
      final productRepo = _PagingProductRepository();
      await tester.pumpWidget(
        AmallApp(homeRepository: homeRepo, productRepository: productRepo),
      );
      await tester.pumpAndSettle();
      expect(productRepo.callCount, 1);

      await tester.drag(
        find.byKey(const Key('home-scroll-view')),
        const Offset(0, -2500),
      );
      await tester.pumpAndSettle();
      expect(productRepo.callCount, 2);
      final scrollableFinder = find
          .descendant(
            of: find.byKey(const Key('home-scroll-view')),
            matching: find.byType(Scrollable),
          )
          .first;
      final before = tester
          .state<ScrollableState>(scrollableFinder)
          .position
          .pixels;
      expect(before, greaterThan(0));

      await tester.tap(find.byKey(const Key('tab-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tab-home')));
      await tester.pumpAndSettle();
      final after = tester
          .state<ScrollableState>(scrollableFinder)
          .position
          .pixels;
      expect(after, closeTo(before, 0.01));
      expect(productRepo.callCount, 2);
      expect(find.byType(HomePage), findsOneWidget);
      final grid = tester.widget<SliverGrid>(
        find.byKey(const Key('home-recommend-grid')),
      );
      expect(grid.delegate.estimatedChildCount, 20);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
