import 'package:amall/app/app.dart';
import 'package:amall/core/api_exception.dart';
import 'package:amall/core/page_result.dart';
import 'package:amall/features/catalog/category_page.dart';
import 'package:amall/features/catalog/product.dart';
import 'package:amall/features/catalog/product_detail_page.dart';
import 'package:amall/features/catalog/product_repository.dart';
import 'package:amall/features/catalog/search_page.dart';
import 'package:amall/features/home/home_repository.dart';
import 'package:amall/features/home/models/banner_item.dart';
import 'package:amall/features/home/models/category_item.dart';
import 'package:amall/features/home/models/home_section.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

const _names = <int, String>{
  101: '横线笔记本',
  102: '按动中性笔',
  103: '活页文件夹',
  104: '帆布笔袋',
  105: '桌面收纳盒',
  106: '复古手账本',
  107: '真无线蓝牙耳机',
  108: '20000mAh 移动电源',
  109: '机械键盘',
  110: '无线静音鼠标',
};

Product _product(int id) {
  return Product(
    id: id,
    name: _names[id] ?? '商品 $id',
    minPriceCent: id == 101 ? 350 : 1000 + id * 10,
    coverUrl: '',
    inStock: true,
  );
}

List<Product> _allProducts() {
  return [for (var id = 101; id <= 136; id++) _product(id)];
}

List<BannerItem> _banners() {
  return const [
    BannerItem(
      id: 1,
      imageUrl: '',
      targetType: BannerTargetType.product,
      targetId: 101,
      sortOrder: 1,
    ),
    BannerItem(
      id: 2,
      imageUrl: '',
      targetType: BannerTargetType.section,
      targetId: 1,
      sortOrder: 2,
    ),
    BannerItem(
      id: 3,
      imageUrl: '',
      targetType: BannerTargetType.section,
      targetId: 3,
      sortOrder: 3,
    ),
  ];
}

List<CategoryItem> _categories() {
  return const [
    CategoryItem(id: 1, name: '数码电子', iconUrl: '', sortOrder: 1),
    CategoryItem(id: 2, name: '服饰鞋包', iconUrl: '', sortOrder: 2),
    CategoryItem(id: 3, name: '家居生活', iconUrl: '', sortOrder: 3),
    CategoryItem(id: 4, name: '食品饮料', iconUrl: '', sortOrder: 4),
    CategoryItem(id: 5, name: '美妆个护', iconUrl: '', sortOrder: 5),
    CategoryItem(id: 6, name: '文具办公', iconUrl: '', sortOrder: 6),
  ];
}

List<HomeSection> _sections() {
  List<Product> products(List<int> ids) => [for (final id in ids) _product(id)];
  return [
    HomeSection(
      id: 1,
      code: 'special',
      name: '特惠推荐',
      sortOrder: 1,
      products: products([101, 102, 107, 111, 113, 119, 125, 134]),
    ),
    HomeSection(
      id: 2,
      code: 'hot',
      name: '爆款推荐',
      sortOrder: 2,
      products: products([103, 107, 109, 114, 115, 122, 127, 133]),
    ),
    HomeSection(
      id: 3,
      code: 'bundle',
      name: '一站买全',
      sortOrder: 3,
      products: products([104, 105, 119, 123, 128, 135]),
    ),
  ];
}

class _ControlledHomeRepository implements HomeRepository {
  _ControlledHomeRepository({this.failSectionsOnce = false});

  bool failSectionsOnce;
  int bannersCalls = 0;
  int categoriesCalls = 0;
  int sectionsCalls = 0;

  @override
  Future<List<BannerItem>> fetchBanners() async {
    bannersCalls++;
    return _banners();
  }

  @override
  Future<List<CategoryItem>> fetchCategories() async {
    categoriesCalls++;
    return _categories();
  }

  @override
  Future<List<HomeSection>> fetchSections() async {
    sectionsCalls++;
    if (failSectionsOnce) {
      failSectionsOnce = false;
      throw const ApiException(ApiErrorType.network, '网络连接失败，请检查网络后重试');
    }
    return _sections();
  }
}

class _ControlledProductRepository implements ProductRepository {
  _ControlledProductRepository({this.failPage2Once = false});

  bool failPage2Once;
  int pageCalls = 0;
  int detailCalls = 0;
  final List<Map<String, Object?>> requests = [];

  List<int> recommendPages() {
    return [
      for (final request in requests)
        if (request['section'] == 'recommend') request['page'] as int,
    ];
  }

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
    pageCalls++;
    requests.add({
      'page': page,
      'size': size,
      'section': section,
      'query': query,
      'categoryId': categoryId,
    });
    if (failPage2Once &&
        page == 2 &&
        section == 'recommend' &&
        query == null &&
        categoryId == null) {
      failPage2Once = false;
      throw const ApiException(ApiErrorType.network, '网络连接失败，请检查网络后重试');
    }
    final all = _allProducts();
    var filtered = all;
    if (query != null && query.isNotEmpty) {
      filtered = all
          .where((product) => product.name.contains(query))
          .toList(growable: false);
    }
    if (categoryId != null) {
      final start = categoryId == 6 ? 101 : 107 + (categoryId - 1) * 6;
      filtered = all
          .where((product) => product.id >= start && product.id < start + 6)
          .toList(growable: false);
    }
    final start = (page - 1) * size;
    final items = start >= filtered.length
        ? const <Product>[]
        : filtered.sublist(
            start,
            start + size > filtered.length ? filtered.length : start + size,
          );
    return PageResult<Product>(
      items: items,
      page: page,
      size: size,
      total: filtered.length,
      hasMore: page * size < filtered.length,
    );
  }

  @override
  Future<ProductDetail> fetchDetail(int id) async {
    detailCalls++;
    final product = _product(id);
    return ProductDetail(
      id: product.id,
      categoryId: 6,
      categoryName: '文具办公',
      name: product.name,
      description: 'A5 规格横线内页笔记本，纸张顺滑不洇墨，适合课堂笔记与日常记录。',
      coverUrl: '',
      images: const <String>[],
      minPriceCent: product.minPriceCent,
      inStock: product.inStock,
      skus: const <ProductSku>[],
    );
  }
}

Future<void> _pumpControlledApp(
  WidgetTester tester, {
  required _ControlledHomeRepository homeRepository,
  required _ControlledProductRepository productRepository,
}) async {
  await tester.pumpWidget(
    AmallApp(
      homeRepository: homeRepository,
      productRepository: productRepository,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

Future<void> _dragHome(WidgetTester tester, {double distance = 700}) async {
  await tester.drag(
    find.byKey(const Key('home-scroll-view')),
    Offset(0, -distance),
  );
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pumpAndSettle();
}

Future<void> _dragUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxDrags = 30,
}) async {
  for (var i = 0; i < maxDrags; i++) {
    if (finder.evaluate().isNotEmpty) {
      return;
    }
    await _dragHome(tester);
  }
  expect(finder, findsWidgets);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('首页分类跳转、再次选择同步与底部Tab状态保持', (tester) async {
    final homeRepository = _ControlledHomeRepository();
    final productRepository = _ControlledProductRepository();
    await _pumpControlledApp(
      tester,
      homeRepository: homeRepository,
      productRepository: productRepository,
    );

    expect(find.text('拾光优选'), findsOneWidget);
    expect(find.byKey(const Key('home-search-bar')), findsOneWidget);
    expect(find.byKey(const Key('home-banner-carousel')), findsOneWidget);
    expect(find.byKey(const Key('home-categories-grid')), findsOneWidget);
    expect(find.byKey(const Key('category-item-6')), findsOneWidget);

    await tester.tap(find.byKey(const Key('category-item-6')));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryPage), findsOneWidget);
    expect(find.byKey(const Key('category-side-selected-6')), findsOneWidget);
    expect(
      find.byKey(const Key('category-products-product-101')),
      findsOneWidget,
    );
    expect(productRepository.requests.last['categoryId'], 6);

    await tester.tap(find.byKey(const Key('category-side-item-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-side-selected-1')), findsOneWidget);
    expect(
      find.byKey(const Key('category-products-product-107')),
      findsOneWidget,
    );
    expect(productRepository.requests.last['categoryId'], 1);
    final pageCallsAfterSwitch = productRepository.pageCalls;

    await tester.tap(find.byKey(const Key('tab-cart')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tab-category')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-side-selected-1')), findsOneWidget);
    expect(productRepository.pageCalls, pageCallsAfterSwitch);

    await tester.tap(find.byKey(const Key('tab-home')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-item-6')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-side-selected-6')), findsOneWidget);
    expect(find.byKey(const Key('category-side-selected-1')), findsNothing);
    expect(productRepository.requests.last['categoryId'], 6);
    expect(
      find.byKey(const Key('category-products-product-101')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('category-products-product-107')),
      findsNothing,
    );
    await _disposeApp(tester);
  });

  testWidgets('首页推荐分页10/10/10/6、到底停止、下一页失败重试', (tester) async {
    final homeRepository = _ControlledHomeRepository();
    final productRepository = _ControlledProductRepository(failPage2Once: true);
    await _pumpControlledApp(
      tester,
      homeRepository: homeRepository,
      productRepository: productRepository,
    );

    expect(productRepository.recommendPages(), [1]);
    for (var i = 0; i < 30; i++) {
      if (productRepository.recommendPages().contains(2)) {
        break;
      }
      await _dragHome(tester, distance: 650);
    }
    expect(productRepository.recommendPages().contains(2), isTrue);
    await _dragUntilFound(tester, find.byKey(const Key('home-more-retry')));
    expect(find.byKey(const Key('home-more-retry')), findsOneWidget);
    expect(
      productRepository.recommendPages().where((page) => page == 2).length,
      1,
    );

    await tester.tap(find.byKey(const Key('home-more-retry')));
    await tester.pumpAndSettle();
    expect(
      productRepository.recommendPages().where((page) => page == 2).length,
      2,
    );

    for (var i = 0; i < 35; i++) {
      if (productRepository.recommendPages().contains(4)) {
        break;
      }
      await _dragHome(tester, distance: 650);
    }
    expect(productRepository.recommendPages().contains(4), isTrue);
    final pages = productRepository.recommendPages();
    expect(pages, [1, 2, 2, 3, 4]);
    expect(pages.where((page) => page >= 5), isEmpty);

    await _dragUntilFound(tester, find.byKey(const Key('home-more-end')));
    expect(find.text('已经到底了'), findsOneWidget);
    final pageCountAfterEnd = productRepository.recommendPages().length;
    for (var i = 0; i < 4; i++) {
      await _dragHome(tester, distance: 650);
    }
    expect(productRepository.recommendPages().length, pageCountAfterEnd);
    expect(
      productRepository.recommendPages().where((page) => page >= 5),
      isEmpty,
    );
    await _disposeApp(tester);
  });

  testWidgets('首页刷新重置分页且一次刷新不产生重复请求', (tester) async {
    final homeRepository = _ControlledHomeRepository();
    final productRepository = _ControlledProductRepository();
    await _pumpControlledApp(
      tester,
      homeRepository: homeRepository,
      productRepository: productRepository,
    );

    for (var i = 0; i < 30; i++) {
      if (productRepository.recommendPages().contains(2)) {
        break;
      }
      await _dragHome(tester, distance: 650);
    }
    expect(productRepository.recommendPages(), [1, 2]);
    expect(homeRepository.bannersCalls, 1);
    expect(homeRepository.categoriesCalls, 1);
    expect(homeRepository.sectionsCalls, 1);

    await tester.tap(find.byKey(const Key('home-refresh-button')));
    await tester.pumpAndSettle();
    expect(homeRepository.bannersCalls, 2);
    expect(homeRepository.categoriesCalls, 2);
    expect(homeRepository.sectionsCalls, 2);
    expect(productRepository.recommendPages(), [1, 2, 1]);

    for (var i = 0; i < 30; i++) {
      if (productRepository
              .recommendPages()
              .where((page) => page == 2)
              .length >=
          2) {
        break;
      }
      await _dragHome(tester, distance: 650);
    }
    expect(productRepository.recommendPages(), [1, 2, 1, 2]);
    await _disposeApp(tester);
  });

  testWidgets('单个首页模块失败时其它模块正常且重试恢复', (tester) async {
    final homeRepository = _ControlledHomeRepository(failSectionsOnce: true);
    final productRepository = _ControlledProductRepository();
    await _pumpControlledApp(
      tester,
      homeRepository: homeRepository,
      productRepository: productRepository,
    );

    expect(homeRepository.bannersCalls, 1);
    expect(homeRepository.categoriesCalls, 1);
    expect(homeRepository.sectionsCalls, 1);
    expect(productRepository.recommendPages(), [1]);
    expect(find.byKey(const Key('home-banner-carousel')), findsOneWidget);
    expect(find.byKey(const Key('home-categories-grid')), findsOneWidget);

    await _dragUntilFound(tester, find.byKey(const Key('sections-retry')));
    expect(find.byKey(const Key('sections-error')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sections-retry')));
    await tester.pumpAndSettle();
    expect(homeRepository.sectionsCalls, 2);
    expect(homeRepository.bannersCalls, 1);
    expect(homeRepository.categoriesCalls, 1);
    expect(productRepository.recommendPages(), [1]);

    await _dragUntilFound(
      tester,
      find.byKey(const Key('home-section-special')),
    );
    expect(find.byKey(const Key('home-section-special')), findsOneWidget);
    await _disposeApp(tester);
  });

  testWidgets('首页搜索笔记本进入详情并返回保留关键词与结果', (tester) async {
    final homeRepository = _ControlledHomeRepository();
    final productRepository = _ControlledProductRepository();
    await _pumpControlledApp(
      tester,
      homeRepository: homeRepository,
      productRepository: productRepository,
    );

    await tester.tap(find.byKey(const Key('home-search-bar')));
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    expect(find.text('输入关键词开始搜索'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('search-input')), ' 笔记本 ');
    await tester.tap(find.byKey(const Key('search-submit')));
    await tester.pumpAndSettle();
    expect(productRepository.requests.last['query'], '笔记本');
    expect(find.byKey(const Key('search-product-101')), findsOneWidget);
    expect(find.text('横线笔记本'), findsOneWidget);

    await tester.tap(find.byKey(const Key('search-product-101')));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailPage), findsOneWidget);
    expect(find.byKey(const Key('detail-name')), findsOneWidget);
    expect(find.text('横线笔记本'), findsOneWidget);
    expect(find.text('¥3.50'), findsOneWidget);
    expect(find.text('加入购物车'), findsNothing);
    expect(find.text('立即购买'), findsNothing);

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
    await _disposeApp(tester);
  });
}
