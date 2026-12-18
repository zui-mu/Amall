import 'package:amall/app/app.dart';
import 'package:amall/core/page_result.dart';
import 'package:amall/features/catalog/product.dart';
import 'package:amall/features/catalog/product_repository.dart';
import 'package:amall/features/home/home_repository.dart';
import 'package:amall/features/home/models/banner_item.dart';
import 'package:amall/features/home/models/category_item.dart';
import 'package:amall/features/home/models/home_section.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class _EmptyProductRepository implements ProductRepository {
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
  Future<ProductDetail> fetchDetail(int id) async {
    throw UnimplementedError('not used');
  }
}

class _EmptyHomeRepository implements HomeRepository {
  @override
  Future<List<BannerItem>> fetchBanners() async => const [];

  @override
  Future<List<CategoryItem>> fetchCategories() async => const [];

  @override
  Future<List<HomeSection>> fetchSections() async => const [];
}

void main() {
  testWidgets('启动页显示拾光优选', (tester) async {
    await tester.pumpWidget(
      AmallApp(
        productRepository: _EmptyProductRepository(),
        homeRepository: _EmptyHomeRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.text('拾光优选'), findsOneWidget);
  });
}
