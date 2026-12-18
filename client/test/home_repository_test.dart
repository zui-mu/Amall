import 'dart:convert';
import 'dart:io';

import 'package:amall/core/api_client.dart';
import 'package:amall/core/api_exception.dart';
import 'package:amall/features/home/home_repository.dart';
import 'package:amall/features/home/models/banner_item.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _loadFixture(String filename) {
  final candidates = [
    File('../fixtures/api/home/$filename'),
    File('fixtures/api/home/$filename'),
  ];
  final file = candidates.firstWhere((candidate) => candidate.existsSync());
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

class _FakeApiClient implements ApiClient {
  _FakeApiClient(this.onGetData);

  final Future<dynamic> Function(String path) onGetData;
  final List<String> requestedPaths = [];

  @override
  Future<dynamic> getData(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) {
    requestedPaths.add(path);
    return onGetData(path);
  }
}

void main() {
  group('DioHomeRepository', () {
    test(
      'fetches and parses shared banners, categories and sections fixtures',
      () async {
        final fixtures = {
          '/home/banners': _loadFixture('banners.json')['data'],
          '/categories': _loadFixture('categories.json')['data'],
          '/home/sections': _loadFixture('sections.json')['data'],
        };
        final api = _FakeApiClient((path) async => fixtures[path]);
        final repository = DioHomeRepository(api);

        final banners = await repository.fetchBanners();
        final categories = await repository.fetchCategories();
        final sections = await repository.fetchSections();

        expect(api.requestedPaths, [
          '/home/banners',
          '/categories',
          '/home/sections',
        ]);
        expect(banners, hasLength(3));
        expect(banners[0], isA<BannerItem>());
        expect(banners[0].targetType, BannerTargetType.product);
        expect(banners[0].targetId, 101);
        expect(banners[1].targetType, BannerTargetType.section);
        expect(banners[1].targetId, 1);
        expect(banners[2].targetId, 3);

        expect(categories, hasLength(6));
        expect(categories.first.name, '数码电子');
        expect(categories.last.name, '文具办公');

        expect(sections, hasLength(3));
        expect(sections.map((section) => section.code), [
          'special',
          'hot',
          'bundle',
        ]);
        expect(sections.map((section) => section.products.length), [8, 8, 6]);
        expect(sections[0].products.first.id, 101);
        expect(sections[0].products.first.minPriceCent, 350);
        expect(sections[0].products.first.inStock, isTrue);
        expect(sections[0].id, 1);
        expect(sections[0].code, 'special');
      },
    );

    test(
      'keeps three requests independent and does not call extra endpoints',
      () async {
        final api = _FakeApiClient((path) async {
          if (path == '/categories') {
            return _loadFixture('categories.json')['data'];
          }
          throw const ApiException(ApiErrorType.network, '网络失败');
        });
        final repository = DioHomeRepository(api);

        await expectLater(
          repository.fetchBanners(),
          throwsA(isA<ApiException>()),
        );
        final categories = await repository.fetchCategories();
        expect(categories, hasLength(6));
        await expectLater(
          repository.fetchSections(),
          throwsA(isA<ApiException>()),
        );
        expect(api.requestedPaths, [
          '/home/banners',
          '/categories',
          '/home/sections',
        ]);

        final singleApi = _FakeApiClient(
          (_) async => _loadFixture('categories.json')['data'],
        );
        final single = DioHomeRepository(singleApi);
        await single.fetchCategories();
        expect(singleApi.requestedPaths, ['/categories']);
      },
    );

    test('handles empty arrays for all three endpoints', () async {
      final api = _FakeApiClient((_) async => <Object>[]);
      final repository = DioHomeRepository(api);
      expect(await repository.fetchBanners(), isEmpty);
      expect(await repository.fetchCategories(), isEmpty);
      expect(await repository.fetchSections(), isEmpty);
    });

    test('rejects non-list data with diagnostic parsing exception', () async {
      final api = _FakeApiClient((_) async => {'items': <Object>[]});
      final repository = DioHomeRepository(api);
      await expectLater(
        repository.fetchBanners(),
        throwsA(
          isA<ApiException>()
              .having((error) => error.type, 'type', ApiErrorType.parsing)
              .having((error) => error.message, 'message', contains('data')),
        ),
      );
      await expectLater(
        repository.fetchCategories(),
        throwsA(isA<ApiException>()),
      );
      await expectLater(
        repository.fetchSections(),
        throwsA(isA<ApiException>()),
      );
    });

    test(
      'propagates item parsing errors from fixtures-shaped payloads',
      () async {
        final api = _FakeApiClient((path) async {
          if (path == '/home/banners') {
            return [
              {
                'id': '1',
                'imageUrl': '/images/banners/banner-1.png',
                'targetType': 'PRODUCT',
                'targetId': 101,
                'sortOrder': 1,
              },
            ];
          }
          if (path == '/categories') {
            return [
              {'id': 1, 'name': '数码电子', 'iconUrl': 123, 'sortOrder': 1},
            ];
          }
          return [
            {
              'id': 1,
              'code': 'special',
              'name': '特惠推荐',
              'sortOrder': 1,
              'products': [
                {
                  'id': 101,
                  'name': '横线笔记本',
                  'minPriceCent': '350',
                  'coverUrl': '',
                  'inStock': true,
                },
              ],
            },
          ];
        });
        final repository = DioHomeRepository(api);
        await expectLater(
          repository.fetchBanners(),
          throwsA(isA<ApiException>()),
        );
        await expectLater(
          repository.fetchCategories(),
          throwsA(isA<ApiException>()),
        );
        await expectLater(
          repository.fetchSections(),
          throwsA(isA<ApiException>()),
        );
      },
    );
  });
}
