import 'package:amall/app/app.dart';
import 'package:amall/app/main_shell.dart';
import 'package:amall/app/routes.dart';
import 'package:amall/core/page_result.dart';
import 'package:amall/features/cart/cart_page.dart';
import 'package:amall/features/catalog/category_page.dart';
import 'package:amall/features/catalog/product.dart';
import 'package:amall/features/catalog/product_repository.dart';
import 'package:amall/features/home/home_page.dart';
import 'package:amall/features/home/home_repository.dart';
import 'package:amall/features/home/models/banner_item.dart';
import 'package:amall/features/home/models/category_item.dart';
import 'package:amall/features/home/models/home_section.dart';
import 'package:amall/features/mine/mine_page.dart';
import 'package:amall/shared/cart_tab_icon.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'support/home_test_data.dart';

class _FakeProductRepository implements ProductRepository {
  _FakeProductRepository({int itemCount = 24})
    : items = List<Product>.generate(itemCount, (index) {
        final id = 101 + index;
        return Product(
          id: id,
          name: index == 0 ? '横线笔记本' : '商品 $id',
          minPriceCent: index == 0 ? 350 : 1000 + index * 100,
          coverUrl: '',
          inStock: true,
        );
      });

  final List<Product> items;
  int callCount = 0;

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
    return PageResult<Product>(
      items: items.take(size).toList(growable: false),
      page: page,
      size: size,
      total: items.length,
      hasMore: items.length > size,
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

class _FakeHomeRepository implements HomeRepository {
  _FakeHomeRepository({
    required this.banners,
    required this.categories,
    required this.sections,
  });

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

_FakeHomeRepository _fixtureHomeRepository() {
  return _FakeHomeRepository(
    banners: fixtureBanners(),
    categories: fixtureCategories(),
    sections: fixtureSections(),
  );
}

Future<_FakeProductRepository> _pumpApp(
  WidgetTester tester, {
  _FakeProductRepository? repository,
  _FakeHomeRepository? homeRepository,
}) async {
  final repo = repository ?? _FakeProductRepository();
  final homeRepo = homeRepository ?? _fixtureHomeRepository();
  await tester.pumpWidget(
    AmallApp(productRepository: repo, homeRepository: homeRepo),
  );
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _tapTab(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

NavigatorState _navigator(WidgetTester tester) {
  return tester.state<NavigatorState>(find.byType(Navigator));
}

void _setViewport(WidgetTester tester, Size size, {double textScale = 1.0}) {
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
}

int _selectedIndex(WidgetTester tester) {
  return tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
}

void main() {
  group('MainShell 四个 Tab', () {
    testWidgets('启动后默认显示首页且四个中文 Tab 正确存在', (tester) async {
      final homeRepo = _fixtureHomeRepository();
      final repo = await _pumpApp(tester, homeRepository: homeRepo);

      expect(find.byType(MainShell), findsOneWidget);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('拾光优选'), findsOneWidget);
      expect(find.byKey(const Key('home-search-bar')), findsOneWidget);
      expect(find.byKey(const Key('home-banner-carousel')), findsOneWidget);
      expect(find.byKey(const Key('home-categories-grid')), findsOneWidget);
      expect(find.byKey(const Key('recommendations-loading')), findsNothing);
      expect(repo.callCount, 1);
      expect(homeRepo.bannersCalls, 1);
      expect(homeRepo.categoriesCalls, 1);
      expect(homeRepo.sectionsCalls, 1);

      final homeScrollable = find
          .descendant(
            of: find.byKey(const Key('home-scroll-view')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('product-card-101')),
        400,
        scrollable: homeScrollable,
        maxScrolls: 30,
      );
      await tester.pumpAndSettle();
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
      expect(tester.takeException(), isNull);

      final nav = find.byType(NavigationBar);
      expect(nav, findsOneWidget);
      for (final label in ['首页', '分类', '购物车', '我的']) {
        expect(
          find.descendant(of: nav, matching: find.text(label)),
          findsOneWidget,
        );
      }
      expect(find.byKey(const Key('tab-home')), findsOneWidget);
      expect(find.byKey(const Key('tab-category')), findsOneWidget);
      expect(find.byKey(const Key('tab-cart')), findsOneWidget);
      expect(find.byKey(const Key('tab-mine')), findsOneWidget);
      expect(_selectedIndex(tester), 0);

      expect(find.byType(CategoryPage, skipOffstage: false), findsNothing);
      expect(find.byType(CartPage, skipOffstage: false), findsNothing);
      expect(find.byType(MinePage, skipOffstage: false), findsNothing);
      expect(find.byType(Badge, skipOffstage: false), findsNothing);

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.home, isNull);
    });

    testWidgets('四个 Tab 可切换且只在首次选中时创建对应页面', (tester) async {
      final homeRepo = _fixtureHomeRepository();
      final repo = await _pumpApp(tester, homeRepository: homeRepo);
      expect(repo.callCount, 1);
      expect(homeRepo.bannersCalls, 1);
      expect(find.byType(CategoryPage, skipOffstage: false), findsNothing);
      expect(find.byType(CartPage, skipOffstage: false), findsNothing);
      expect(find.byType(MinePage, skipOffstage: false), findsNothing);

      await _tapTab(tester, 'tab-category');
      expect(_selectedIndex(tester), 1);
      expect(find.byType(CategoryPage), findsOneWidget);
      expect(find.byType(CartPage, skipOffstage: false), findsNothing);
      expect(find.byType(MinePage, skipOffstage: false), findsNothing);
      expect(find.byKey(const Key('category-sidebar')), findsOneWidget);
      expect(find.byKey(const Key('category-side-selected-1')), findsOneWidget);
      expect(
        find.byKey(const Key('category-products-product-101')),
        findsOneWidget,
      );
      final categoryElement = tester.element(find.byType(CategoryPage));

      await _tapTab(tester, 'tab-cart');
      expect(_selectedIndex(tester), 2);
      expect(find.byType(CartPage), findsOneWidget);
      expect(find.byType(MinePage, skipOffstage: false), findsNothing);
      expect(find.text('购物车还是空的'), findsOneWidget);
      expect(find.byKey(const Key('cart-browse')), findsOneWidget);
      final cartElement = tester.element(find.byType(CartPage));

      await _tapTab(tester, 'tab-mine');
      expect(_selectedIndex(tester), 3);
      expect(find.byType(MinePage), findsOneWidget);
      expect(find.text('游客'), findsOneWidget);
      final mineElement = tester.element(find.byType(MinePage));

      await _tapTab(tester, 'tab-home');
      expect(_selectedIndex(tester), 0);
      expect(find.byType(HomePage), findsOneWidget);
      expect(repo.callCount, 2);

      await _tapTab(tester, 'tab-category');
      expect(
        identical(tester.element(find.byType(CategoryPage)), categoryElement),
        isTrue,
      );
      await _tapTab(tester, 'tab-cart');
      expect(
        identical(tester.element(find.byType(CartPage)), cartElement),
        isTrue,
      );
      await _tapTab(tester, 'tab-mine');
      expect(
        identical(tester.element(find.byType(MinePage)), mineElement),
        isTrue,
      );
      expect(repo.callCount, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('切换 Tab 与重复点击当前 Tab 不重复请求商品接口或重建页面', (tester) async {
      final homeRepo = _fixtureHomeRepository();
      final repo = await _pumpApp(tester, homeRepository: homeRepo);
      final homeElement = tester.element(find.byType(HomePage));
      expect(repo.callCount, 1);
      expect(homeRepo.bannersCalls, 1);

      await _tapTab(tester, 'tab-home');
      expect(repo.callCount, 1);
      expect(
        identical(tester.element(find.byType(HomePage)), homeElement),
        isTrue,
      );

      await _tapTab(tester, 'tab-category');
      final categoryElement = tester.element(find.byType(CategoryPage));
      await _tapTab(tester, 'tab-category');
      expect(
        identical(tester.element(find.byType(CategoryPage)), categoryElement),
        isTrue,
      );
      expect(find.byType(CategoryPage), findsOneWidget);

      await _tapTab(tester, 'tab-cart');
      final cartElement = tester.element(find.byType(CartPage));
      await _tapTab(tester, 'tab-cart');
      expect(
        identical(tester.element(find.byType(CartPage)), cartElement),
        isTrue,
      );

      await _tapTab(tester, 'tab-mine');
      await _tapTab(tester, 'tab-home');
      await _tapTab(tester, 'tab-home');
      expect(repo.callCount, 2);
      expect(homeRepo.bannersCalls, 1);
      expect(homeRepo.categoriesCalls, 2);
      expect(homeRepo.sectionsCalls, 1);
      expect(
        identical(tester.element(find.byType(HomePage)), homeElement),
        isTrue,
      );
    });

    testWidgets('切换 Tab 保留滚动位置，购物车去逛逛回到原首页', (tester) async {
      _setViewport(tester, const Size(375, 812));
      final homeRepo = _fixtureHomeRepository();
      final repo = await _pumpApp(tester, homeRepository: homeRepo);
      final scrollView = find.byKey(const Key('home-scroll-view'));
      await tester.drag(scrollView, const Offset(0, -650));
      await tester.pumpAndSettle();
      final scrollableFinder = find
          .descendant(of: scrollView, matching: find.byType(Scrollable))
          .first;
      final offsetBefore = tester
          .state<ScrollableState>(scrollableFinder)
          .position
          .pixels;
      expect(offsetBefore, greaterThan(0));

      await _tapTab(tester, 'tab-category');
      expect(find.byType(CategoryPage), findsOneWidget);
      await _tapTab(tester, 'tab-cart');
      expect(find.byType(CartPage), findsOneWidget);

      await tester.tap(find.byKey(const Key('cart-browse')));
      await tester.pumpAndSettle();

      expect(_selectedIndex(tester), 0);
      expect(find.byType(HomePage), findsOneWidget);
      expect(repo.callCount, 2);
      expect(homeRepo.bannersCalls, 1);
      final offsetAfter = tester
          .state<ScrollableState>(scrollableFinder.first)
          .position
          .pixels;
      expect(offsetAfter, closeTo(offsetBefore, 0.01));
      expect(find.byType(CartPage, skipOffstage: false), findsOneWidget);
    });

    testWidgets('购物车角标组件仅在数量大于 0 时显示', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                CartTabIcon(selected: false, itemCount: null),
                CartTabIcon(selected: true, itemCount: 0),
                CartTabIcon(selected: true, itemCount: 3),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(Badge), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });
  });

  group('统一命名路由与参数', () {
    testWidgets('商品路由支持参数对象、Map 与查询参数传递商品 ID', (tester) async {
      await _pumpApp(tester);
      final navigator = _navigator(tester);

      navigator.pushNamed(
        AppRoutes.product,
        arguments: const ProductRouteArguments(101),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('product-route-page')), findsOneWidget);
      expect(find.text('横线笔记本'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      navigator.pop();
      await tester.pumpAndSettle();

      navigator.pushNamed(AppRoutes.product, arguments: {'productId': 202});
      await tester.pumpAndSettle();
      expect(find.text('商品 202'), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();

      navigator.pushNamed('/product?productId=303');
      await tester.pumpAndSettle();
      expect(find.text('商品 303'), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();
    });

    testWidgets('搜索路由支持可选关键词及类型校验', (tester) async {
      await _pumpApp(tester);
      final navigator = _navigator(tester);

      navigator.pushNamed(AppRoutes.search);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('search-route-page')), findsOneWidget);
      expect(find.text('输入关键词开始搜索'), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();

      navigator.pushNamed(
        AppRoutes.search,
        arguments: const SearchRouteArguments(keyword: ' 笔记本 '),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('search-products')), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('search-input')))
            .controller!
            .text,
        '笔记本',
      );
      navigator.pop();
      await tester.pumpAndSettle();

      navigator.pushNamed(AppRoutes.search, arguments: {'keyword': '耳机'});
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('search-input')))
            .controller!
            .text,
        '耳机',
      );
      navigator.pop();
      await tester.pumpAndSettle();

      navigator.pushNamed('/search?keyword=好物');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('search-input')))
            .controller!
            .text,
        '好物',
      );
      navigator.pop();
      await tester.pumpAndSettle();

      navigator.pushNamed(AppRoutes.search, arguments: {'keyword': 123});
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('route-error-page')), findsOneWidget);
      expect(find.text('搜索参数异常'), findsWidgets);
      navigator.pop();
      await tester.pumpAndSettle();
    });

    testWidgets('专题路由区分专题 ID 与栏目 code 并进行校验', (tester) async {
      await _pumpApp(tester);
      final navigator = _navigator(tester);

      navigator.pushNamed(AppRoutes.section, arguments: {'code': 'special'});
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('section-route-page')), findsOneWidget);
      expect(find.text('特惠推荐'), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();

      navigator.pushNamed(AppRoutes.section, arguments: {'id': 3});
      await tester.pumpAndSettle();
      expect(find.text('一站买全'), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();

      navigator.pushNamed(
        AppRoutes.section,
        arguments: const SectionRouteArguments(id: 1, code: 'hot'),
      );
      await tester.pumpAndSettle();
      expect(find.text('爆款推荐'), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();

      navigator.pushNamed('/section?code=bundle');
      await tester.pumpAndSettle();
      expect(find.text('一站买全'), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();

      navigator.pushNamed(AppRoutes.section, arguments: {'id': 0});
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('route-error-page')), findsOneWidget);
      expect(find.text('专题参数异常'), findsWidgets);
      navigator.pop();
      await tester.pumpAndSettle();

      navigator.pushNamed(AppRoutes.section);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('route-error-page')), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();
    });

    testWidgets('商品 ID 缺失、零、负数或非法类型时显示参数异常页且不崩溃', (tester) async {
      await _pumpApp(tester);
      final navigator = _navigator(tester);
      final cases = <String, Object?>{
        '缺失': null,
        'null 字段': {'productId': null},
        '零': {'productId': 0},
        '负数': {'productId': -5},
        '字符串类型': {'productId': '101'},
        '小数类型': {'productId': 101.0},
        '对象负数': const ProductRouteArguments(-1),
        '查询参数非法': '/product?productId=abc',
        '查询参数零': '/product?productId=0',
      };

      for (final entry in cases.entries) {
        final routeName =
            entry.value is String && (entry.value as String).startsWith('/')
            ? entry.value as String
            : AppRoutes.product;
        final arguments =
            entry.value is String && (entry.value as String).startsWith('/')
            ? null
            : entry.value;
        navigator.pushNamed(routeName, arguments: arguments);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('route-error-page')),
          findsOneWidget,
          reason: 'case ${entry.key}',
        );
        expect(find.text('商品参数异常'), findsWidgets);
        expect(tester.takeException(), isNull, reason: 'case ${entry.key}');
        await tester.tap(find.byKey(const Key('route-error-back')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('route-error-page')), findsNothing);
        expect(find.byType(MainShell), findsOneWidget);
      }
    });

    testWidgets('未知路由显示统一 404 页面并支持返回与回首页', (tester) async {
      await _pumpApp(tester);
      final navigator = _navigator(tester);

      navigator.pushNamed('/not-exist-page');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('not-found-page')), findsOneWidget);
      expect(find.text('404'), findsOneWidget);
      expect(find.text('页面不存在'), findsOneWidget);
      expect(find.textContaining('/not-exist-page'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.byKey(const Key('not-found-back')));
      await tester.pumpAndSettle();
      expect(find.byType(MainShell), findsOneWidget);
      expect(_selectedIndex(tester), 0);

      await _tapTab(tester, 'tab-cart');
      navigator.pushNamed('/another-missing-page');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('not-found-page')), findsOneWidget);
      await tester.tap(find.byKey(const Key('not-found-home')));
      await tester.pumpAndSettle();
      expect(find.byType(MainShell), findsOneWidget);
      expect(_selectedIndex(tester), 0);
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('二级页面覆盖主导航，返回后恢复原 Tab、页面状态且不重复请求', (tester) async {
      final repo = await _pumpApp(tester);
      final navigator = _navigator(tester);

      for (final entry in {
        'tab-category': 1,
        'tab-cart': 2,
        'tab-mine': 3,
      }.entries) {
        await _tapTab(tester, entry.key);
        expect(_selectedIndex(tester), entry.value);
        final pageType = switch (entry.value) {
          1 => CategoryPage,
          2 => CartPage,
          _ => MinePage,
        };
        expect(find.byType(pageType), findsOneWidget);

        navigator.pushNamed(
          AppRoutes.product,
          arguments: {'productId': 500 + entry.value},
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('product-route-page')), findsOneWidget);
        expect(find.text('商品 ${500 + entry.value}'), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(MainShell), findsOneWidget);
        expect(_selectedIndex(tester), entry.value);
        expect(find.byType(pageType), findsOneWidget);
        expect(repo.callCount, 2);
      }

      await _tapTab(tester, 'tab-home');
      expect(find.byType(HomePage), findsOneWidget);
      expect(repo.callCount, 2);
    });
  });

  group('响应式与大字体布局', () {
    testWidgets('320/375/430/768/1280 宽度及大字体下切换四个 Tab 无布局异常', (tester) async {
      final sizes = <Size>[
        const Size(320, 640),
        const Size(375, 812),
        const Size(430, 932),
        const Size(768, 1024),
        const Size(1280, 800),
      ];
      for (final size in sizes) {
        for (final scale in [1.0, 1.5]) {
          _setViewport(tester, size, textScale: scale);
          final repo = await _pumpApp(tester);
          expect(tester.takeException(), isNull, reason: '$size scale $scale');
          final content = find.byKey(const Key('main-content-area'));
          expect(content, findsOneWidget);
          expect(tester.getSize(content).width, lessThanOrEqualTo(1180.0));
          expect(find.byType(NavigationBar), findsOneWidget);
          for (final tabKey in [
            'tab-category',
            'tab-cart',
            'tab-mine',
            'tab-home',
          ]) {
            await _tapTab(tester, tabKey);
            expect(
              tester.takeException(),
              isNull,
              reason: '$size scale $scale $tabKey',
            );
          }
          expect(repo.callCount, 2);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }
      }
    });
  });
}
