import 'dart:async';

import 'package:amall/app/app.dart';
import 'package:amall/app/theme.dart';
import 'package:amall/core/api_exception.dart';
import 'package:amall/core/page_result.dart';
import 'package:amall/features/catalog/product.dart';
import 'package:amall/features/catalog/product_repository.dart';
import 'package:amall/features/home/home_controller.dart';
import 'package:amall/features/home/home_page.dart';
import 'package:amall/features/home/home_repository.dart';
import 'package:amall/features/home/models/banner_item.dart';
import 'package:amall/features/home/models/category_item.dart';
import 'package:amall/features/home/models/home_section.dart';
import 'package:amall/features/home/widgets/home_banner_carousel.dart';
import 'package:amall/features/home/widgets/home_section_block.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'support/home_test_data.dart';

class _FakeHomeRepository implements HomeRepository {
  _FakeHomeRepository({
    this.banners = const [],
    this.categories = const [],
    this.sections = const [],
    this.onBanners,
    this.onCategories,
    this.onSections,
  });

  final List<BannerItem> banners;
  final List<CategoryItem> categories;
  final List<HomeSection> sections;
  Future<List<BannerItem>> Function(int call)? onBanners;
  Future<List<CategoryItem>> Function(int call)? onCategories;
  Future<List<HomeSection>> Function(int call)? onSections;

  int bannersCalls = 0;
  int categoriesCalls = 0;
  int sectionsCalls = 0;

  @override
  Future<List<BannerItem>> fetchBanners() {
    bannersCalls++;
    return onBanners?.call(bannersCalls) ?? Future.value(banners);
  }

  @override
  Future<List<CategoryItem>> fetchCategories() {
    categoriesCalls++;
    return onCategories?.call(categoriesCalls) ?? Future.value(categories);
  }

  @override
  Future<List<HomeSection>> fetchSections() {
    sectionsCalls++;
    return onSections?.call(sectionsCalls) ?? Future.value(sections);
  }
}

class _FakeProductRepository implements ProductRepository {
  _FakeProductRepository({
    List<Product>? items,
    this.total,
    this.hasMore = false,
    this.onFetch,
  }) : items = items ?? recommendationProducts();

  final List<Product> items;
  final int? total;
  final bool hasMore;
  Future<PageResult<Product>> Function(
    int callCount,
    int page,
    int size,
    String? section,
  )?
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
    if (onFetch != null) {
      return onFetch!(callCount, page, size, section);
    }
    final pageItems = items.take(size).toList(growable: false);
    return Future.value(
      PageResult<Product>(
        items: pageItems,
        page: page,
        size: size,
        total: total ?? items.length,
        hasMore: hasMore,
      ),
    );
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
      minPriceCent: id == 101 ? 350 : 1000,
      inStock: true,
      skus: const <ProductSku>[],
    );
  }
}

void _setViewport(WidgetTester tester, Size size, {double textScale = 1.0}) {
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
}

Future<void> _pumpHome(
  WidgetTester tester, {
  required _FakeHomeRepository homeRepository,
  required _FakeProductRepository productRepository,
  ValueChanged<CategoryItem>? onSelectCategory,
  bool active = true,
  bool settle = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: HomePage(
          homeRepository: homeRepository,
          productRepository: productRepository,
          active: active,
          onSelectCategory: onSelectCategory,
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required _FakeHomeRepository homeRepository,
  required _FakeProductRepository productRepository,
}) async {
  await tester.pumpWidget(
    AmallApp(
      homeRepository: homeRepository,
      productRepository: productRepository,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _disposeTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

Finder get _homeScrollable => find
    .descendant(
      of: find.byKey(const Key('home-scroll-view')),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    350,
    scrollable: _homeScrollable,
    maxScrolls: 40,
  );
  await tester.pumpAndSettle();
}

PageController _pageController(WidgetTester tester) {
  final pageView = tester.widget<PageView>(find.byType(PageView));
  return pageView.controller!;
}

void main() {
  group('HomeController', () {
    test('四组请求并发启动，模块状态独立且销毁后忽略迟到响应', () async {
      final bannersCompleter = Completer<List<BannerItem>>();
      final categoriesCompleter = Completer<List<CategoryItem>>();
      final sectionsCompleter = Completer<List<HomeSection>>();
      final productsCompleter = Completer<PageResult<Product>>();
      final homeRepo = _FakeHomeRepository(
        onBanners: (_) => bannersCompleter.future,
        onCategories: (_) => categoriesCompleter.future,
        onSections: (_) => sectionsCompleter.future,
      );
      final productRepo = _FakeProductRepository(
        onFetch: (call, page, size, section) => productsCompleter.future,
      );
      final controller = HomeController(
        homeRepository: homeRepo,
        productRepository: productRepo,
      );

      final loadFuture = controller.loadAll();
      expect(homeRepo.bannersCalls, 1);
      expect(homeRepo.categoriesCalls, 1);
      expect(homeRepo.sectionsCalls, 1);
      expect(productRepo.callCount, 1);
      expect(controller.banners.isLoading, isTrue);
      expect(controller.categories.isLoading, isTrue);
      expect(controller.sections.isLoading, isTrue);
      expect(controller.recommendations.isLoading, isTrue);

      bannersCompleter.complete(fixtureBanners());
      await Future<void>.delayed(Duration.zero);
      expect(controller.banners.isSuccess, isTrue);
      expect(controller.banners.data, hasLength(3));
      expect(controller.categories.isLoading, isTrue);
      expect(controller.sections.isLoading, isTrue);
      expect(controller.recommendations.isLoading, isTrue);

      categoriesCompleter.complete(fixtureCategories());
      sectionsCompleter.complete(fixtureSections());
      productsCompleter.complete(
        PageResult<Product>(
          items: recommendationProducts(),
          page: 1,
          size: 10,
          total: 36,
          hasMore: true,
        ),
      );
      await loadFuture;
      expect(controller.categories.isSuccess, isTrue);
      expect(controller.categories.data, hasLength(6));
      expect(controller.sections.isSuccess, isTrue);
      expect(controller.sections.data, hasLength(3));
      expect(controller.recommendations.isSuccess, isTrue);
      expect(controller.recommendations.data!.items, hasLength(10));
      expect(productRepo.requests.single, {
        'page': 1,
        'size': 10,
        'section': 'recommend',
      });
      controller.dispose();

      final lateCompleter = Completer<List<BannerItem>>();
      final lateRepo = _FakeHomeRepository(
        onBanners: (_) => lateCompleter.future,
      );
      final lateController = HomeController(
        homeRepository: lateRepo,
        productRepository: _FakeProductRepository(),
      );
      var notifications = 0;
      lateController.addListener(() => notifications++);
      final lateFuture = lateController.loadBanners();
      expect(notifications, 1);
      lateController.dispose();
      lateCompleter.complete(fixtureBanners());
      await lateFuture;
      expect(notifications, 1);
    });
  });

  group('HomePage 数据展示与交互', () {
    testWidgets('首页展示搜索栏、3轮播、6分类、3专题及猜你喜欢10件，101仍为¥3.50', (tester) async {
      _setViewport(tester, const Size(430, 932));
      final homeRepo = _FakeHomeRepository(
        banners: fixtureBanners(),
        categories: fixtureCategories(),
        sections: fixtureSections(),
      );
      final productRepo = _FakeProductRepository(total: 36, hasMore: true);
      await _pumpHome(
        tester,
        homeRepository: homeRepo,
        productRepository: productRepo,
      );

      expect(homeRepo.bannersCalls, 1);
      expect(homeRepo.categoriesCalls, 1);
      expect(homeRepo.sectionsCalls, 1);
      expect(productRepo.callCount, 1);
      expect(productRepo.requests.single, {
        'page': 1,
        'size': 10,
        'section': 'recommend',
      });

      expect(find.byKey(const Key('home-search-bar')), findsOneWidget);
      expect(find.byType(HomeBannerCarousel), findsOneWidget);
      expect(find.byKey(const Key('home-banner-carousel')), findsOneWidget);
      expect(find.byType(PageView), findsOneWidget);
      for (var index = 0; index < 3; index++) {
        expect(find.byKey(Key('banner-indicator-$index')), findsOneWidget);
      }
      expect(find.byKey(const Key('home-categories-grid')), findsOneWidget);
      for (final category in fixtureCategories()) {
        expect(find.byKey(Key('category-item-${category.id}')), findsOneWidget);
        expect(find.text(category.name), findsOneWidget);
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const Key('category-icon-placeholder-1')),
        findsOneWidget,
      );

      await _scrollTo(tester, find.byKey(const Key('home-section-special')));
      final special = tester.widget<HomeSectionBlock>(
        find.byKey(const Key('home-section-special')),
      );
      expect(special.section.code, 'special');
      expect(special.section.products.map((p) => p.id).toList(), [
        101,
        102,
        107,
        111,
        113,
        119,
        125,
        134,
      ]);
      expect(find.text('特惠推荐'), findsOneWidget);
      expect(
        find.byKey(const Key('section-special-product-101')),
        findsOneWidget,
      );

      await _scrollTo(tester, find.byKey(const Key('home-section-hot')));
      final hot = tester.widget<HomeSectionBlock>(
        find.byKey(const Key('home-section-hot')),
      );
      expect(hot.section.products.map((p) => p.id).toList(), [
        103,
        107,
        109,
        114,
        115,
        122,
        127,
        133,
      ]);
      expect(find.text('爆款推荐'), findsOneWidget);

      await _scrollTo(tester, find.byKey(const Key('home-section-bundle')));
      final bundle = tester.widget<HomeSectionBlock>(
        find.byKey(const Key('home-section-bundle')),
      );
      expect(bundle.section.products.map((p) => p.id).toList(), [
        104,
        105,
        119,
        123,
        128,
        135,
      ]);
      expect(find.text('一站买全'), findsOneWidget);

      await _scrollTo(tester, find.byKey(const Key('home-recommend-title')));
      expect(find.text('猜你喜欢'), findsOneWidget);
      expect(find.byKey(const Key('home-recommend-total')), findsOneWidget);
      expect(find.text('共 36 件商品'), findsOneWidget);
      final grid = tester.widget<SliverGrid>(
        find.byKey(const Key('home-recommend-grid')),
      );
      expect(grid.delegate.estimatedChildCount, 10);
      await _scrollTo(tester, find.byKey(const Key('product-card-101')));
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
      expect(find.byKey(const Key('home-search-bar')), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('home-search-bar'))).dy,
        lessThan(100),
      );
      expect(tester.takeException(), isNull);
      await _disposeTree(tester);
    });

    testWidgets('轮播0张不创建PageView、不崩溃并显示空占位', (tester) async {
      _setViewport(tester, const Size(430, 932));
      final homeRepo = _FakeHomeRepository(
        banners: const [],
        categories: fixtureCategories(),
        sections: fixtureSections(),
      );
      await _pumpHome(
        tester,
        homeRepository: homeRepo,
        productRepository: _FakeProductRepository(),
      );

      expect(find.byType(PageView), findsNothing);
      expect(find.byKey(const Key('banners-empty')), findsOneWidget);
      expect(find.text('暂无轮播'), findsOneWidget);
      expect(find.byKey(const Key('home-categories-grid')), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
      await _disposeTree(tester);
    });

    testWidgets('单张轮播展示指示点但不启动自动播放', (tester) async {
      _setViewport(tester, const Size(430, 932));
      final homeRepo = _FakeHomeRepository(
        banners: [fixtureBanners().first],
        categories: const [],
        sections: const [],
      );
      await _pumpHome(
        tester,
        homeRepository: homeRepo,
        productRepository: _FakeProductRepository(items: const []),
      );

      expect(find.byType(PageView), findsOneWidget);
      expect(find.byKey(const Key('banner-indicator-0')), findsOneWidget);
      expect(find.byKey(const Key('banner-indicator-1')), findsNothing);
      final controller = _pageController(tester);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(controller.page?.round(), 0);
      await _disposeTree(tester);
    });

    testWidgets('多张轮播自动切换并循环，支持手动滑动和指示点点击', (tester) async {
      _setViewport(tester, const Size(430, 932));
      final homeRepo = _FakeHomeRepository(
        banners: fixtureBanners(),
        categories: const [],
        sections: const [],
      );
      await _pumpHome(
        tester,
        homeRepository: homeRepo,
        productRepository: _FakeProductRepository(items: const []),
      );

      final controller = _pageController(tester);
      expect(controller.page?.round(), 0);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(controller.page?.round(), 1);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(controller.page?.round(), 2);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(controller.page?.round(), 0);

      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(controller.page?.round(), 1);

      await tester.tap(find.byKey(const Key('banner-indicator-2')));
      await tester.pumpAndSettle();
      expect(controller.page?.round(), 2);
      await _disposeTree(tester);
    });

    testWidgets('轮播按PRODUCT与SECTION目标跳转，搜索/分类/专题/商品入口接入统一路由', (tester) async {
      _setViewport(tester, const Size(430, 932));
      final homeRepo = _FakeHomeRepository(
        banners: fixtureBanners(),
        categories: fixtureCategories(),
        sections: fixtureSections(),
      );
      final productRepo = _FakeProductRepository(total: 36, hasMore: true);
      await _pumpApp(
        tester,
        homeRepository: homeRepo,
        productRepository: productRepo,
      );

      await tester.tap(find.byKey(const Key('home-search-bar')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('search-route-page')), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('banner-item-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('product-route-page')), findsOneWidget);
      expect(find.text('横线笔记本'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('banner-indicator-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('banner-item-2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('section-route-page')), findsOneWidget);
      expect(find.text('特惠推荐'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('banner-indicator-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('banner-item-3')));
      await tester.pumpAndSettle();
      expect(find.text('一站买全'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category-item-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('category-side-selected-1')), findsOneWidget);
      expect(
        find.byKey(const Key('category-products-product-101')),
        findsOneWidget,
      );
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
      await tester.tap(find.byKey(const Key('tab-home')));
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const Key('section-view-all-special')),
      );
      await tester.tap(find.byKey(const Key('section-view-all-special')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('section-route-page')), findsOneWidget);
      expect(find.text('特惠推荐'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const Key('section-special-product-101')),
      );
      await tester.tap(find.byKey(const Key('section-special-product-101')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('product-route-page')), findsOneWidget);
      expect(find.text('横线笔记本'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await _scrollTo(tester, find.byKey(const Key('product-card-101')));
      await tester.tap(find.byKey(const Key('product-card-101')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('product-route-page')), findsOneWidget);
      expect(find.text('横线笔记本'), findsOneWidget);
      expect(homeRepo.bannersCalls, 1);
      expect(
        productRepo.requests
            .where((request) => request['section'] == 'recommend')
            .length,
        1,
      );
      await _disposeTree(tester);
    });

    testWidgets('空分类、空专题、空推荐分别显示空态', (tester) async {
      _setViewport(tester, const Size(430, 932));
      final homeRepo = _FakeHomeRepository(
        banners: [fixtureBanners().first],
        categories: const [],
        sections: const [],
      );
      await _pumpHome(
        tester,
        homeRepository: homeRepo,
        productRepository: _FakeProductRepository(items: const []),
      );
      expect(find.byKey(const Key('categories-empty')), findsOneWidget);
      expect(find.text('暂无分类'), findsOneWidget);
      expect(find.byKey(const Key('sections-empty')), findsOneWidget);
      expect(find.text('暂无推荐专题'), findsOneWidget);
      await _scrollTo(tester, find.byKey(const Key('recommendations-empty')));
      expect(find.text('暂无推荐商品'), findsOneWidget);
      await _disposeTree(tester);
    });

    testWidgets('图片缺失或网络失败时轮播和分类显示占位，商品卡沿用占位逻辑', (tester) async {
      _setViewport(tester, const Size(430, 932));
      final product = Product(
        id: 101,
        name: '横线笔记本',
        minPriceCent: 350,
        coverUrl: '',
        inStock: true,
      );
      final homeRepo = _FakeHomeRepository(
        banners: [
          BannerItem(
            id: 1,
            imageUrl: '',
            targetType: BannerTargetType.product,
            targetId: 101,
            sortOrder: 1,
          ),
          BannerItem(
            id: 2,
            imageUrl: '/images/banners/not-found.png',
            targetType: BannerTargetType.product,
            targetId: 102,
            sortOrder: 2,
          ),
        ],
        categories: const [
          CategoryItem(id: 1, name: '数码电子', iconUrl: '', sortOrder: 1),
          CategoryItem(
            id: 2,
            name: '服饰鞋包',
            iconUrl: '/images/categories/not-found.png',
            sortOrder: 2,
          ),
        ],
        sections: const [],
      );
      await _pumpHome(
        tester,
        homeRepository: homeRepo,
        productRepository: _FakeProductRepository(items: [product], total: 1),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('banner-image-placeholder-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('category-icon-placeholder-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('category-icon-placeholder-2')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('banner-indicator-1')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const Key('banner-image-placeholder-2')),
        findsOneWidget,
      );
      await _scrollTo(tester, find.byKey(const Key('product-card-101')));
      expect(
        find.byKey(const Key('product-image-placeholder-101')),
        findsOneWidget,
      );
      await _disposeTree(tester);
    });

    testWidgets('离开首页Tab暂停轮播，返回后恢复且不重复启动计时器或请求', (tester) async {
      _setViewport(tester, const Size(430, 932));
      final homeRepo = _FakeHomeRepository(
        banners: fixtureBanners(),
        categories: const [],
        sections: const [],
      );
      final productRepo = _FakeProductRepository(items: const []);
      await _pumpApp(
        tester,
        homeRepository: homeRepo,
        productRepository: productRepo,
      );
      final controller = _pageController(tester);
      expect(controller.page?.round(), 0);

      await tester.tap(find.byKey(const Key('tab-category')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      expect(controller.page?.round(), 0);

      await tester.tap(find.byKey(const Key('tab-home')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(controller.page?.round(), 1);

      await tester.tap(find.byKey(const Key('tab-cart')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tab-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tab-home')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(controller.page?.round(), 2);
      expect(homeRepo.bannersCalls, 1);
      expect(productRepo.callCount, 1);
      expect(tester.takeException(), isNull);
      await _disposeTree(tester);
    });

    testWidgets('应用进入后台暂停自动轮播，恢复后继续', (tester) async {
      _setViewport(tester, const Size(430, 932));
      final homeRepo = _FakeHomeRepository(
        banners: fixtureBanners(),
        categories: const [],
        sections: const [],
      );
      await _pumpHome(
        tester,
        homeRepository: homeRepo,
        productRepository: _FakeProductRepository(items: const []),
      );
      final controller = _pageController(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      expect(controller.page?.round(), 0);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(controller.page?.round(), 1);
      await _disposeTree(tester);
    });
  });

  group('HomePage 模块独立失败与重试', () {
    _FixtureShort shortData() {
      final product = Product(
        id: 101,
        name: '横线笔记本',
        minPriceCent: 350,
        coverUrl: '',
        inStock: true,
      );
      return _FixtureShort(
        banner: fixtureBanners().first,
        category: fixtureCategories().first,
        section: HomeSection(
          id: 1,
          code: 'special',
          name: '特惠推荐',
          sortOrder: 1,
          products: [product],
        ),
        page: PageResult<Product>(
          items: [product],
          page: 1,
          size: 10,
          total: 1,
          hasMore: false,
        ),
      );
    }

    Future<void> expectIndependentRetry(
      WidgetTester tester, {
      required String target,
      required _FakeHomeRepository homeRepo,
      required _FakeProductRepository productRepo,
    }) async {
      _setViewport(tester, const Size(430, 1200));
      await _pumpHome(
        tester,
        homeRepository: homeRepo,
        productRepository: productRepo,
      );

      expect(find.byKey(Key('$target-error')), findsOneWidget);
      expect(find.byKey(Key('$target-retry')), findsOneWidget);
      if (target != 'banners') {
        expect(find.byKey(const Key('home-banner-carousel')), findsOneWidget);
      }
      if (target != 'categories') {
        expect(find.byKey(const Key('category-item-1')), findsOneWidget);
      }
      if (target != 'sections') {
        expect(find.byKey(const Key('home-section-special')), findsOneWidget);
      }
      if (target != 'recommendations') {
        expect(find.byKey(const Key('product-card-101')), findsOneWidget);
      }

      await tester.tap(find.byKey(Key('$target-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(Key('$target-retry')), findsNothing);
      expect(homeRepo.bannersCalls, target == 'banners' ? 2 : 1);
      expect(homeRepo.categoriesCalls, target == 'categories' ? 2 : 1);
      expect(homeRepo.sectionsCalls, target == 'sections' ? 2 : 1);
      expect(productRepo.callCount, target == 'recommendations' ? 2 : 1);
      if (target == 'banners') {
        expect(find.byKey(const Key('home-banner-carousel')), findsOneWidget);
      }
      if (target == 'categories') {
        expect(find.byKey(const Key('category-item-1')), findsOneWidget);
      }
      if (target == 'sections') {
        expect(find.byKey(const Key('home-section-special')), findsOneWidget);
      }
      if (target == 'recommendations') {
        expect(find.byKey(const Key('product-card-101')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await _disposeTree(tester);
    }

    testWidgets('轮播失败仅影响轮播，重试只重新请求轮播', (tester) async {
      final data = shortData();
      final homeRepo = _FakeHomeRepository(
        categories: [data.category],
        sections: [data.section],
        onBanners: (call) async {
          if (call == 1) {
            throw const ApiException(ApiErrorType.network, '轮播网络失败');
          }
          return [data.banner];
        },
      );
      final productRepo = _FakeProductRepository(
        onFetch: (call, page, size, section) async => data.page,
      );
      await expectIndependentRetry(
        tester,
        target: 'banners',
        homeRepo: homeRepo,
        productRepo: productRepo,
      );
    });

    testWidgets('分类失败仅影响分类，重试只重新请求分类', (tester) async {
      final data = shortData();
      final homeRepo = _FakeHomeRepository(
        banners: [data.banner],
        sections: [data.section],
        onCategories: (call) async {
          if (call == 1) {
            throw const ApiException(ApiErrorType.network, '分类网络失败');
          }
          return [data.category];
        },
      );
      final productRepo = _FakeProductRepository(
        onFetch: (call, page, size, section) async => data.page,
      );
      await expectIndependentRetry(
        tester,
        target: 'categories',
        homeRepo: homeRepo,
        productRepo: productRepo,
      );
    });

    testWidgets('专题失败仅影响专题，重试只重新请求专题', (tester) async {
      final data = shortData();
      final homeRepo = _FakeHomeRepository(
        banners: [data.banner],
        categories: [data.category],
        onSections: (call) async {
          if (call == 1) {
            throw const ApiException(ApiErrorType.network, '专题网络失败');
          }
          return [data.section];
        },
      );
      final productRepo = _FakeProductRepository(
        onFetch: (call, page, size, section) async => data.page,
      );
      await expectIndependentRetry(
        tester,
        target: 'sections',
        homeRepo: homeRepo,
        productRepo: productRepo,
      );
    });

    testWidgets('推荐失败仅影响推荐，重试只重新请求推荐', (tester) async {
      final data = shortData();
      final homeRepo = _FakeHomeRepository(
        banners: [data.banner],
        categories: [data.category],
        sections: [data.section],
      );
      final productRepo = _FakeProductRepository(
        onFetch: (call, page, size, section) async {
          if (call == 1) {
            throw const ApiException(ApiErrorType.network, '推荐网络失败');
          }
          return data.page;
        },
      );
      await expectIndependentRetry(
        tester,
        target: 'recommendations',
        homeRepo: homeRepo,
        productRepo: productRepo,
      );
    });
  });

  group('HomePage 响应式与大字体', () {
    testWidgets('320/430/1280 宽度与大字体下首页可滚动且无布局溢出', (tester) async {
      final sizes = <(Size, double)>[
        (const Size(320, 640), 1.5),
        (const Size(430, 932), 1.0),
        (const Size(1280, 800), 1.5),
      ];
      for (final entry in sizes) {
        _setViewport(tester, entry.$1, textScale: entry.$2);
        final homeRepo = _FakeHomeRepository(
          banners: fixtureBanners(),
          categories: fixtureCategories(),
          sections: fixtureSections(),
        );
        await _pumpHome(
          tester,
          homeRepository: homeRepo,
          productRepository: _FakeProductRepository(total: 36, hasMore: true),
        );
        expect(
          tester.takeException(),
          isNull,
          reason: '${entry.$1} scale ${entry.$2}',
        );
        await _scrollTo(tester, find.byKey(const Key('product-card-101')));
        expect(
          tester.takeException(),
          isNull,
          reason: 'scroll ${entry.$1} scale ${entry.$2}',
        );
        await _disposeTree(tester);
      }
    });
  });
}

class _FixtureShort {
  const _FixtureShort({
    required this.banner,
    required this.category,
    required this.section,
    required this.page,
  });

  final BannerItem banner;
  final CategoryItem category;
  final HomeSection section;
  final PageResult<Product> page;
}
