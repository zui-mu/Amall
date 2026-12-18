// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../features/auth/login_page.dart';
import '../features/auth/session_controller.dart';
import '../features/cart/cart_controller.dart';
import '../features/catalog/product_detail_page.dart';
import '../features/catalog/product_repository.dart';
import '../features/catalog/search_page.dart';
import '../features/home/home_repository.dart';
import '../features/home/section_page.dart';
import '../features/orders/order_controller.dart';
import 'main_shell.dart';
import 'route_error_page.dart';

class ProductRouteArguments {
  const ProductRouteArguments(this.productId);

  final int productId;
}

class SearchRouteArguments {
  const SearchRouteArguments({this.keyword});

  final String? keyword;
}

class SectionRouteArguments {
  const SectionRouteArguments({this.id, this.code});

  final int? id;
  final String? code;
}

class _RouteParseResult<T> {
  const _RouteParseResult.success(this.value) : error = null;
  const _RouteParseResult.failure(this.error) : value = null;

  final T? value;
  final String? error;

  bool get isValid => error == null;
}

class AppRoutes {
  const AppRoutes._();

  static const String home = '/';
  static const String search = '/search';
  static const String section = '/section';
  static const String product = '/product';
  static const String login = '/login';

  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    ProductRepository? productRepository,
    HomeRepository? homeRepository,
    SessionController? sessionController,
    CartController? cartController,
    OrderController? orderController,
  }) {
    final rawName = settings.name ?? home;
    Uri uri;
    try {
      uri = Uri.parse(rawName);
    } on FormatException {
      return MaterialPageRoute<dynamic>(
        settings: settings,
        builder: (_) =>
            NotFoundPage(key: const Key('not-found-page'), routeName: rawName),
      );
    }
    final path = uri.path.isEmpty ? home : uri.path;
    switch (path) {
      case home:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => MainShell(
            productRepository: productRepository,
            homeRepository: homeRepository,
            sessionController: sessionController,
            cartController: cartController,
            orderController: orderController,
          ),
        );
      case product:
        final result = _parseProductArguments(
          settings.arguments,
          uri.queryParameters,
        );
        if (!result.isValid) {
          return MaterialPageRoute<dynamic>(
            settings: settings,
            builder: (_) => RouteErrorPage(
              key: const Key('route-error-page'),
              title: '商品参数异常',
              message: result.error!,
            ),
          );
        }
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => ProductDetailPage(
            key: const Key('product-route-page'),
            productId: result.value!,
            repository: productRepository,
            cartController: cartController,
            sessionController: sessionController,
          ),
        );
      case search:
        final result = _parseSearchArguments(
          settings.arguments,
          uri.queryParameters,
        );
        if (!result.isValid) {
          return MaterialPageRoute<dynamic>(
            settings: settings,
            builder: (_) => RouteErrorPage(
              key: const Key('route-error-page'),
              title: '搜索参数异常',
              message: result.error!,
            ),
          );
        }
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => SearchPage(
            key: const Key('search-route-page'),
            keyword: result.value,
            productRepository: productRepository,
          ),
        );
      case section:
        final result = _parseSectionArguments(
          settings.arguments,
          uri.queryParameters,
        );
        if (!result.isValid) {
          return MaterialPageRoute<dynamic>(
            settings: settings,
            builder: (_) => RouteErrorPage(
              key: const Key('route-error-page'),
              title: '专题参数异常',
              message: result.error!,
            ),
          );
        }
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => SectionPage(
            key: const Key('section-route-page'),
            sectionId: result.value!.id,
            sectionCode: result.value!.code,
            homeRepository: homeRepository,
            productRepository: productRepository,
          ),
        );
      case login:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => LoginPage(
            key: const Key('login-route-page'),
            sessionController: sessionController ?? SessionController.guest(),
          ),
        );
      default:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => NotFoundPage(
            key: const Key('not-found-page'),
            routeName: rawName,
          ),
        );
    }
  }

  static _RouteParseResult<int> _parseProductArguments(
    Object? arguments,
    Map<String, String> queryParameters,
  ) {
    Object? raw;
    var fromQuery = false;
    var provided = false;
    if (arguments is ProductRouteArguments) {
      raw = arguments.productId;
      provided = true;
    } else if (arguments is int) {
      raw = arguments;
      provided = true;
    } else if (arguments is Map) {
      if (arguments.containsKey('productId')) {
        raw = arguments['productId'];
      } else if (arguments.containsKey('id')) {
        raw = arguments['id'];
      } else {
        return const _RouteParseResult<int>.failure('缺少商品编号');
      }
      provided = true;
    } else if (arguments != null) {
      return const _RouteParseResult<int>.failure('商品编号格式不正确');
    }
    if (!provided) {
      if (queryParameters.containsKey('productId') ||
          queryParameters.containsKey('id')) {
        raw = queryParameters['productId'] ?? queryParameters['id'];
        fromQuery = true;
        provided = true;
      }
    }
    if (!provided || raw == null) {
      return const _RouteParseResult<int>.failure('缺少商品编号');
    }
    int? parsed;
    if (fromQuery && raw is String) {
      parsed = int.tryParse(raw.trim());
    } else if (raw is int) {
      parsed = raw;
    } else {
      return const _RouteParseResult<int>.failure('商品编号格式不正确');
    }
    if (parsed == null || parsed <= 0) {
      return const _RouteParseResult<int>.failure('商品编号必须是大于 0 的整数');
    }
    return _RouteParseResult<int>.success(parsed);
  }

  static _RouteParseResult<String?> _parseSearchArguments(
    Object? arguments,
    Map<String, String> queryParameters,
  ) {
    Object? raw;
    var provided = false;
    if (arguments is SearchRouteArguments) {
      raw = arguments.keyword;
      provided = true;
    } else if (arguments is String) {
      raw = arguments;
      provided = true;
    } else if (arguments is Map) {
      raw = arguments.containsKey('keyword') ? arguments['keyword'] : null;
      provided = true;
    } else if (arguments != null) {
      return const _RouteParseResult<String?>.failure('搜索关键词必须是文本');
    }
    if (!provided && queryParameters.containsKey('keyword')) {
      raw = queryParameters['keyword'];
      provided = true;
    }
    if (raw == null) {
      return const _RouteParseResult<String?>.success(null);
    }
    if (raw is! String) {
      return const _RouteParseResult<String?>.failure('搜索关键词必须是文本');
    }
    final trimmed = raw.trim();
    return _RouteParseResult<String?>.success(trimmed.isEmpty ? null : trimmed);
  }

  static _RouteParseResult<SectionRouteArguments> _parseSectionArguments(
    Object? arguments,
    Map<String, String> queryParameters,
  ) {
    Object? rawId;
    Object? rawCode;
    var fromQuery = false;
    var recognized = false;
    if (arguments is SectionRouteArguments) {
      rawId = arguments.id;
      rawCode = arguments.code;
      recognized = true;
    } else if (arguments is int) {
      rawId = arguments;
      recognized = true;
    } else if (arguments is String) {
      rawCode = arguments;
      recognized = true;
    } else if (arguments is Map) {
      rawId = arguments.containsKey('id')
          ? arguments['id']
          : arguments['sectionId'];
      rawCode = arguments.containsKey('code')
          ? arguments['code']
          : arguments['sectionCode'];
      recognized = true;
    } else if (arguments != null) {
      return const _RouteParseResult<SectionRouteArguments>.failure(
        '专题参数格式不正确',
      );
    }
    if (!recognized) {
      final hasQueryId =
          queryParameters.containsKey('id') ||
          queryParameters.containsKey('sectionId');
      final hasQueryCode =
          queryParameters.containsKey('code') ||
          queryParameters.containsKey('sectionCode');
      if (hasQueryId || hasQueryCode) {
        rawId = queryParameters['id'] ?? queryParameters['sectionId'];
        rawCode = queryParameters['code'] ?? queryParameters['sectionCode'];
        fromQuery = true;
        recognized = true;
      }
    }
    if (!recognized) {
      return const _RouteParseResult<SectionRouteArguments>.failure(
        '缺少专题编号或栏目编码',
      );
    }
    int? id;
    if (rawId != null) {
      if (rawId is int) {
        id = rawId;
      } else if (fromQuery && rawId is String) {
        id = int.tryParse(rawId.trim());
      } else {
        return const _RouteParseResult<SectionRouteArguments>.failure(
          '专题编号必须是大于 0 的整数',
        );
      }
      if (id == null || id <= 0) {
        return const _RouteParseResult<SectionRouteArguments>.failure(
          '专题编号必须是大于 0 的整数',
        );
      }
    }
    String? code;
    if (rawCode != null) {
      if (rawCode is! String) {
        return const _RouteParseResult<SectionRouteArguments>.failure(
          '栏目编码必须是文本',
        );
      }
      final trimmed = rawCode.trim();
      if (trimmed.isEmpty) {
        return const _RouteParseResult<SectionRouteArguments>.failure(
          '栏目编码不能为空',
        );
      }
      code = trimmed;
    }
    if (id == null && code == null) {
      return const _RouteParseResult<SectionRouteArguments>.failure(
        '缺少专题编号或栏目编码',
      );
    }
    return _RouteParseResult<SectionRouteArguments>.success(
      SectionRouteArguments(id: id, code: code),
    );
  }
}
