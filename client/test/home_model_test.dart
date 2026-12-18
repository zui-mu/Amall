import 'dart:convert';
import 'dart:io';

import 'package:amall/core/api_client.dart';
import 'package:amall/core/api_exception.dart';
import 'package:amall/features/home/models/banner_item.dart';
import 'package:amall/features/home/models/category_item.dart';
import 'package:amall/features/home/models/home_section.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _loadFixture(String filename) {
  final candidates = [
    File('../fixtures/api/home/$filename'),
    File('fixtures/api/home/$filename'),
  ];
  final file = candidates.firstWhere((candidate) => candidate.existsSync());
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

Matcher _parsingErrorWith(String field) {
  return throwsA(
    isA<ApiException>()
        .having((error) => error.type, 'type', ApiErrorType.parsing)
        .having((error) => error.message, 'message', contains(field)),
  );
}

void main() {
  group('BannerItem', () {
    test('parses shared banners contract fixture', () {
      final envelope = _loadFixture('banners.json');
      final data = envelope['data'] as List<dynamic>;
      final banners = data.map(BannerItem.fromJson).toList();

      expect(envelope['code'], 'OK');
      expect(envelope['message'], '成功');
      expect(banners, hasLength(3));
      expect(banners[0].id, 1);
      expect(banners[0].imageUrl, '/images/banners/banner-1.png');
      expect(banners[0].targetType, BannerTargetType.product);
      expect(banners[0].targetId, 101);
      expect(banners[0].sortOrder, 1);
      expect(banners[1].id, 2);
      expect(banners[1].targetType, BannerTargetType.section);
      expect(banners[1].targetId, 1);
      expect(banners[2].id, 3);
      expect(banners[2].targetType, BannerTargetType.section);
      expect(banners[2].targetId, 3);
      expect(BannerTargetType.product.wireValue, 'PRODUCT');
      expect(BannerTargetType.section.wireValue, 'SECTION');
    });

    test(
      'normalizes missing, null or blank image path for placeholder logic',
      () {
        final base = {
          'id': 1,
          'targetType': 'PRODUCT',
          'targetId': 101,
          'sortOrder': 1,
        };
        expect(BannerItem.fromJson(base).imageUrl, '');
        expect(BannerItem.fromJson({...base, 'imageUrl': null}).imageUrl, '');
        expect(BannerItem.fromJson({...base, 'imageUrl': '   '}).imageUrl, '');
        expect(
          BannerItem.fromJson({...base, 'imageUrl': ' /images/a.png '})
              .imageUrl,
          '/images/a.png',
        );
        expect(resolveResourceUrl(''), '');
        expect(
          resolveResourceUrl(
            '/images/banners/banner-1.png',
            serverBaseUrl: 'http://example.test',
          ),
          'http://example.test/images/banners/banner-1.png',
        );
        expect(
          resolveResourceUrl(
            '/images/banners/banner-1.png',
            serverBaseUrl: 'http://example.test',
          ),
          isNot(contains('/api/v1/images')),
        );
      },
    );

    test('rejects non-object, invalid id, target id and sort order types', () {
      expect(() => BannerItem.fromJson('not-map'), _parsingErrorWith('对象'));
      final valid = {
        'id': 1,
        'imageUrl': '/images/banners/banner-1.png',
        'targetType': 'PRODUCT',
        'targetId': 101,
        'sortOrder': 1,
      };
      expect(
        () => BannerItem.fromJson({...valid, 'id': '1'}),
        _parsingErrorWith('id'),
      );
      expect(
        () => BannerItem.fromJson({...valid}..remove('id')),
        _parsingErrorWith('id'),
      );
      expect(
        () => BannerItem.fromJson({...valid, 'id': 0}),
        _parsingErrorWith('id'),
      );
      expect(
        () => BannerItem.fromJson({...valid, 'id': -1}),
        _parsingErrorWith('id'),
      );
      expect(
        () => BannerItem.fromJson({...valid, 'targetId': '101'}),
        _parsingErrorWith('targetId'),
      );
      expect(
        () => BannerItem.fromJson({...valid, 'targetId': 0}),
        _parsingErrorWith('targetId'),
      );
      expect(
        () => BannerItem.fromJson({...valid, 'sortOrder': 1.5}),
        _parsingErrorWith('sortOrder'),
      );
      expect(
        () => BannerItem.fromJson({...valid, 'imageUrl': 123}),
        _parsingErrorWith('imageUrl'),
      );
    });

    test('rejects missing, non-string or unknown targetType instead of miscasting it', () {
      final valid = {
        'id': 1,
        'imageUrl': '/images/banners/banner-1.png',
        'targetType': 'PRODUCT',
        'targetId': 101,
        'sortOrder': 1,
      };
      expect(
        () => BannerItem.fromJson({...valid, 'targetType': 'CATEGORY'}),
        throwsA(
          isA<ApiException>()
              .having((error) => error.type, 'type', ApiErrorType.parsing)
              .having(
                (error) => error.message,
                'message',
                contains('targetType'),
              ),
        ),
      );
      expect(
        () => BannerItem.fromJson({...valid, 'targetType': 1}),
        _parsingErrorWith('targetType'),
      );
      expect(
        () => BannerItem.fromJson({...valid}..remove('targetType')),
        _parsingErrorWith('targetType'),
      );
    });
  });

  group('CategoryItem', () {
    test('parses shared categories contract fixture', () {
      final envelope = _loadFixture('categories.json');
      final categories = (envelope['data'] as List<dynamic>)
          .map(CategoryItem.fromJson)
          .toList();

      expect(categories, hasLength(6));
      expect(categories.map((item) => item.id).toList(), [1, 2, 3, 4, 5, 6]);
      expect(categories.map((item) => item.name).toList(), [
        '数码电子',
        '服饰鞋包',
        '家居生活',
        '食品饮料',
        '美妆个护',
        '文具办公',
      ]);
      expect(categories.map((item) => item.iconUrl).toList(), [
        '/images/categories/digital.png',
        '/images/categories/apparel.png',
        '/images/categories/home.png',
        '/images/categories/food.png',
        '/images/categories/beauty.png',
        '/images/categories/stationery.png',
      ]);
      expect(categories.map((item) => item.sortOrder).toList(), [
        1,
        2,
        3,
        4,
        5,
        6,
      ]);
    });

    test('allows missing, null or blank iconUrl', () {
      final base = {'id': 1, 'name': '数码电子', 'sortOrder': 1};
      expect(CategoryItem.fromJson(base).iconUrl, '');
      expect(CategoryItem.fromJson({...base, 'iconUrl': null}).iconUrl, '');
      expect(CategoryItem.fromJson({...base, 'iconUrl': '  '}).iconUrl, '');
    });

    test('rejects invalid json, id and field types', () {
      final valid = {
        'id': 1,
        'name': '数码电子',
        'iconUrl': '/images/categories/digital.png',
        'sortOrder': 1,
      };
      expect(() => CategoryItem.fromJson([1]), _parsingErrorWith('对象'));
      expect(
        () => CategoryItem.fromJson({...valid, 'id': '1'}),
        _parsingErrorWith('id'),
      );
      expect(
        () => CategoryItem.fromJson({...valid, 'id': 0}),
        _parsingErrorWith('id'),
      );
      expect(
        () => CategoryItem.fromJson({...valid, 'id': -3}),
        _parsingErrorWith('id'),
      );
      expect(
        () => CategoryItem.fromJson({...valid}..remove('id')),
        _parsingErrorWith('id'),
      );
      expect(
        () => CategoryItem.fromJson({...valid, 'name': 1}),
        _parsingErrorWith('name'),
      );
      expect(
        () => CategoryItem.fromJson({...valid, 'name': '   '}),
        _parsingErrorWith('name'),
      );
      expect(
        () => CategoryItem.fromJson({...valid, 'iconUrl': 1}),
        _parsingErrorWith('iconUrl'),
      );
      expect(
        () => CategoryItem.fromJson({...valid, 'sortOrder': '1'}),
        _parsingErrorWith('sortOrder'),
      );
    });
  });

  group('HomeSection', () {
    test(
      'parses shared sections contract fixture and reuses Product.fromJson',
      () {
        final envelope = _loadFixture('sections.json');
        final sections = (envelope['data'] as List<dynamic>)
            .map(HomeSection.fromJson)
            .toList();

        expect(sections, hasLength(3));
        expect(sections.map((section) => section.id).toList(), [1, 2, 3]);
        expect(sections.map((section) => section.code).toList(), [
          'special',
          'hot',
          'bundle',
        ]);
        expect(sections.map((section) => section.name).toList(), [
          '特惠推荐',
          '爆款推荐',
          '一站买全',
        ]);
        expect(sections.map((section) => section.sortOrder).toList(), [
          1,
          2,
          3,
        ]);
        expect(sections.map((section) => section.products.length).toList(), [
          8,
          8,
          6,
        ]);

        final product101 = sections[0].products.firstWhere(
          (product) => product.id == 101,
        );
        expect(product101.name, '横线笔记本');
        expect(product101.minPriceCent, 350);
        expect(product101.coverUrl, '/images/products/101-1.png');
        expect(product101.inStock, isTrue);
        expect(sections[0].products.map((product) => product.id).toList(), [
          101,
          102,
          107,
          111,
          113,
          119,
          125,
          134,
        ]);
        expect(sections[1].products.map((product) => product.id).toList(), [
          103,
          107,
          109,
          114,
          115,
          122,
          127,
          133,
        ]);
        expect(sections[2].products.map((product) => product.id).toList(), [
          104,
          105,
          119,
          123,
          128,
          135,
        ]);
        expect(findId(sections, 'special'), contains(107));
        expect(findId(sections, 'hot'), contains(107));
        expect(findId(sections, 'special'), contains(119));
        expect(findId(sections, 'bundle'), contains(119));
      },
    );

    test('accepts empty products array and blank product cover', () {
      final section = HomeSection.fromJson({
        'id': 3,
        'code': 'bundle',
        'name': '一站买全',
        'sortOrder': 3,
        'products': [
          {
            'id': 104,
            'name': '帆布笔袋',
            'minPriceCent': 1800,
            'coverUrl': '',
            'inStock': false,
          },
        ],
      });
      expect(section.id, 3);
      expect(section.code, 'bundle');
      expect(section.products.single.coverUrl, '');
      expect(section.products.single.inStock, isFalse);

      final empty = HomeSection.fromJson({
        'id': 3,
        'code': 'bundle',
        'name': '一站买全',
        'sortOrder': 3,
        'products': [],
      });
      expect(empty.products, isEmpty);
    });

    test('rejects malformed objects, products type and invalid nested product price', () {
      final valid = {
        'id': 1,
        'code': 'special',
        'name': '特惠推荐',
        'sortOrder': 1,
        'products': <Object>[],
      };
      expect(() => HomeSection.fromJson('bad'), _parsingErrorWith('对象'));
      expect(
        () => HomeSection.fromJson({...valid, 'id': '1'}),
        _parsingErrorWith('id'),
      );
      expect(
        () => HomeSection.fromJson({...valid, 'id': 0}),
        _parsingErrorWith('id'),
      );
      expect(
        () => HomeSection.fromJson({...valid, 'code': ''}),
        _parsingErrorWith('code'),
      );
      expect(
        () => HomeSection.fromJson({...valid, 'code': 1}),
        _parsingErrorWith('code'),
      );
      expect(
        () => HomeSection.fromJson({...valid, 'name': 1}),
        _parsingErrorWith('name'),
      );
      expect(
        () => HomeSection.fromJson({...valid, 'sortOrder': '1'}),
        _parsingErrorWith('sortOrder'),
      );
      expect(
        () => HomeSection.fromJson({...valid, 'products': 'no'}),
        _parsingErrorWith('products'),
      );
      expect(
        () => HomeSection.fromJson({...valid}..remove('products')),
        _parsingErrorWith('products'),
      );
      expect(
        () => HomeSection.fromJson({
          ...valid,
          'products': [
            {
              'id': 101,
              'name': '横线笔记本',
              'minPriceCent': '350',
              'coverUrl': '/images/products/101-1.png',
              'inStock': true,
            },
          ],
        }),
        _parsingErrorWith('minPriceCent'),
      );
    });
  });
}

List<int> findId(List<HomeSection> sections, String code) {
  return sections
      .firstWhere((section) => section.code == code)
      .products
      .map((product) => product.id)
      .toList();
}
