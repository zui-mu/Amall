import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:amall/core/api_client.dart';
import 'package:amall/core/api_exception.dart';
import 'package:amall/features/home/home_api.dart';
import 'package:amall/features/home/home_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

String _loadFixtureRaw(String filename) {
  final candidates = [
    File('../fixtures/api/home/$filename'),
    File('fixtures/api/home/$filename'),
  ];
  return candidates
      .firstWhere((candidate) => candidate.existsSync())
      .readAsStringSync();
}

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.onFetch);

  final Future<ResponseBody> Function(RequestOptions options) onFetch;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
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

DioApiClient _clientWith(_RecordingAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  return DioApiClient(dio: dio, serverBaseUrl: 'http://example.test');
}

void main() {
  group('HomeApi paths and envelopes', () {
    test('uses /api/v1 prefix once for all three endpoints and returns fixture data', () async {
      final responses = {
        '/api/v1/home/banners': _loadFixtureRaw('banners.json'),
        '/api/v1/categories': _loadFixtureRaw('categories.json'),
        '/api/v1/home/sections': _loadFixtureRaw('sections.json'),
      };
      final adapter = _RecordingAdapter((options) async {
        final raw = responses[options.uri.path];
        if (raw == null) {
          return _jsonResponse({
            'code': 'NOT_FOUND',
            'message': '资源不存在',
            'data': null,
          }, statusCode: 404);
        }
        return ResponseBody.fromString(
          raw,
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final api = HomeApi(_clientWith(adapter));

      final bannersData = await api.fetchBannersData();
      final categoriesData = await api.fetchCategoriesData();
      final sectionsData = await api.fetchSectionsData();

      expect(
        adapter.requests.map((request) => request.uri.toString()).toList(),
        [
          'http://example.test/api/v1/home/banners',
          'http://example.test/api/v1/categories',
          'http://example.test/api/v1/home/sections',
        ],
      );
      for (final request in adapter.requests) {
        expect(request.uri.path, isNot(contains('/api/v1/api/v1')));
        expect('/api/v1/'.allMatches(request.uri.path).length, 1);
      }
      expect(bannersData, isA<List<dynamic>>());
      expect((bannersData as List<dynamic>), hasLength(3));
      expect((categoriesData as List<dynamic>), hasLength(6));
      expect((sectionsData as List<dynamic>), hasLength(3));
    });

    test(
      'DioHomeRepository parses full fixture envelopes through DioApiClient',
      () async {
        final responses = {
          '/api/v1/home/banners': _loadFixtureRaw('banners.json'),
          '/api/v1/categories': _loadFixtureRaw('categories.json'),
          '/api/v1/home/sections': _loadFixtureRaw('sections.json'),
        };
        final adapter = _RecordingAdapter((options) async {
          final raw = responses[options.uri.path]!;
          return ResponseBody.fromString(
            raw,
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });
        final repository = DioHomeRepository(_clientWith(adapter));

        final banners = await repository.fetchBanners();
        final categories = await repository.fetchCategories();
        final sections = await repository.fetchSections();

        expect(banners, hasLength(3));
        expect(categories, hasLength(6));
        expect(sections, hasLength(3));
        expect(sections[0].products.first.minPriceCent, 350);
        expect(adapter.requests, hasLength(3));
      },
    );

    test(
      'maps business, HTTP, timeout, network and malformed JSON errors',
      () async {
        final businessAdapter = _RecordingAdapter(
          (options) async => _jsonResponse({
            'code': 'NOT_FOUND',
            'message': '资源不存在',
            'data': null,
          }),
        );
        final businessRepo = DioHomeRepository(_clientWith(businessAdapter));
        await expectLater(
          businessRepo.fetchCategories(),
          throwsA(
            isA<ApiException>()
                .having((error) => error.type, 'type', ApiErrorType.business)
                .having((error) => error.code, 'code', 'NOT_FOUND')
                .having((error) => error.message, 'message', '资源不存在'),
          ),
        );

        final httpAdapter = _RecordingAdapter(
          (options) async => _jsonResponse({
            'code': 'INTERNAL_ERROR',
            'message': '服务器内部错误',
            'data': null,
          }, statusCode: 500),
        );
        final httpRepo = DioHomeRepository(_clientWith(httpAdapter));
        await expectLater(
          httpRepo.fetchBanners(),
          throwsA(
            isA<ApiException>()
                .having((error) => error.type, 'type', ApiErrorType.http)
                .having((error) => error.statusCode, 'statusCode', 500)
                .having((error) => error.code, 'code', 'INTERNAL_ERROR'),
          ),
        );

        final timeoutAdapter = _RecordingAdapter((options) async {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.receiveTimeout,
          );
        });
        final timeoutRepo = DioHomeRepository(_clientWith(timeoutAdapter));
        await expectLater(
          timeoutRepo.fetchSections(),
          throwsA(
            isA<ApiException>().having(
              (error) => error.type,
              'type',
              ApiErrorType.timeout,
            ),
          ),
        );

        final networkAdapter = _RecordingAdapter((options) async {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        });
        final networkRepo = DioHomeRepository(_clientWith(networkAdapter));
        await expectLater(
          networkRepo.fetchBanners(),
          throwsA(
            isA<ApiException>().having(
              (error) => error.type,
              'type',
              ApiErrorType.network,
            ),
          ),
        );

        final malformedAdapter = _RecordingAdapter(
          (options) async => ResponseBody.fromString(
            '<html>not json</html>',
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          ),
        );
        final malformedRepo = DioHomeRepository(_clientWith(malformedAdapter));
        await expectLater(
          malformedRepo.fetchSections(),
          throwsA(
            isA<ApiException>().having(
              (error) => error.type,
              'type',
              ApiErrorType.parsing,
            ),
          ),
        );
      },
    );
  });
}
