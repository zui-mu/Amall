import 'dart:convert';
import 'dart:io';

import 'package:amall/features/catalog/product.dart';
import 'package:amall/features/home/models/banner_item.dart';
import 'package:amall/features/home/models/category_item.dart';
import 'package:amall/features/home/models/home_section.dart';

Map<String, dynamic> loadHomeFixtureEnvelope(String filename) {
  final candidates = [
    File('../fixtures/api/home/$filename'),
    File('fixtures/api/home/$filename'),
  ];
  final file = candidates.firstWhere((candidate) => candidate.existsSync());
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

List<BannerItem> fixtureBanners() {
  final data = loadHomeFixtureEnvelope('banners.json')['data'] as List<dynamic>;
  return data.map(BannerItem.fromJson).toList(growable: false);
}

List<CategoryItem> fixtureCategories() {
  final data =
      loadHomeFixtureEnvelope('categories.json')['data'] as List<dynamic>;
  return data.map(CategoryItem.fromJson).toList(growable: false);
}

List<HomeSection> fixtureSections() {
  final data =
      loadHomeFixtureEnvelope('sections.json')['data'] as List<dynamic>;
  return data.map(HomeSection.fromJson).toList(growable: false);
}

List<Product> recommendationProducts() {
  const definitions = <(int, String, int)>[
    (101, '横线笔记本', 350),
    (102, '按动中性笔', 150),
    (103, '活页文件夹', 1200),
    (104, '帆布笔袋', 1800),
    (105, '桌面收纳盒', 2590),
    (106, '复古手账本', 1990),
    (107, '真无线蓝牙耳机', 12900),
    (108, '20000mAh 移动电源', 12900),
    (109, '机械键盘', 19900),
    (110, '无线静音鼠标', 4900),
  ];
  return definitions
      .map(
        (item) => Product(
          id: item.$1,
          name: item.$2,
          minPriceCent: item.$3,
          coverUrl: '/images/products/${item.$1}-1.png',
          inStock: true,
        ),
      )
      .toList(growable: false);
}
