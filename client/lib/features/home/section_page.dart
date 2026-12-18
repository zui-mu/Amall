import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/api_client.dart';
import '../../core/api_exception.dart';
import '../catalog/product.dart';
import '../catalog/product_browse_controller.dart';
import '../catalog/product_repository.dart';
import '../catalog/widgets/browse_product_view.dart';
import 'home_repository.dart';
import 'models/home_section.dart';

class SectionPage extends StatefulWidget {
  const SectionPage({
    super.key,
    this.sectionId,
    this.sectionCode,
    this.homeRepository,
    this.productRepository,
  });

  final int? sectionId;
  final String? sectionCode;
  final HomeRepository? homeRepository;
  final ProductRepository? productRepository;

  @override
  State<SectionPage> createState() => _SectionPageState();
}

class _SectionPageState extends State<SectionPage> {
  late final HomeRepository _homeRepository;
  late final ProductRepository _productRepository;
  ProductBrowseController? _browseController;
  String? _code;
  String? _title;
  bool _resolving = false;
  bool _notFound = false;
  Object? _resolutionError;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    final client = DioApiClient();
    _homeRepository = widget.homeRepository ?? DioHomeRepository(client);
    _productRepository =
        widget.productRepository ?? DioProductRepository(client);
    unawaited(_resolve());
  }

  @override
  void dispose() {
    _generation++;
    final controller = _browseController;
    if (controller != null) {
      controller.removeListener(_onBrowseChanged);
      controller.dispose();
    }
    super.dispose();
  }

  void _onBrowseChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _resolve() async {
    final generation = ++_generation;
    final explicit = widget.sectionCode?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      _startProducts(explicit);
      unawaited(_loadTitleFromSections(explicit, generation));
      return;
    }
    setState(() {
      _resolving = true;
      _notFound = false;
      _resolutionError = null;
    });
    try {
      final sections = await _homeRepository.fetchSections();
      if (!mounted || generation != _generation) {
        return;
      }
      HomeSection? matched;
      for (final section in sections) {
        if (section.id == widget.sectionId) {
          matched = section;
          break;
        }
      }
      if (matched == null) {
        setState(() {
          _resolving = false;
          _notFound = true;
        });
        return;
      }
      _startProducts(matched.code, title: matched.name);
      setState(() {
        _resolving = false;
        _notFound = false;
        _resolutionError = null;
        _title = matched!.name;
      });
    } catch (error) {
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _resolving = false;
        _resolutionError = error;
      });
    }
  }

  Future<void> _loadTitleFromSections(String code, int generation) async {
    try {
      final sections = await _homeRepository.fetchSections();
      if (!mounted || generation != _generation) {
        return;
      }
      for (final section in sections) {
        if (section.code == code) {
          setState(() {
            _title = section.name;
          });
          return;
        }
      }
    } catch (_) {
      // Product loading by explicit section code does not depend on the title lookup.
    }
  }

  void _startProducts(String code, {String? title}) {
    final previous = _browseController;
    if (previous != null) {
      previous.removeListener(_onBrowseChanged);
      previous.dispose();
    }
    final controller = ProductBrowseController(
      repository: _productRepository,
      filter: ProductFilter(section: code),
    )..addListener(_onBrowseChanged);
    _browseController = controller;
    _code = code;
    if (title != null) {
      _title = title;
    }
    unawaited(controller.loadInitial());
  }

  void _retryResolution() {
    unawaited(_resolve());
  }

  void _openProduct(Product product) {
    Navigator.of(context).pushNamed(
      AppRoutes.product,
      arguments: ProductRouteArguments(product.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_resolving) {
      return Scaffold(
        appBar: AppBar(title: Text(_title ?? '专题')),
        body: const SafeArea(
          child: Center(
            child: CircularProgressIndicator(key: Key('section-resolving')),
          ),
        ),
      );
    }
    if (_notFound) {
      return Scaffold(
        appBar: AppBar(title: Text(_title ?? '专题')),
        body: const SafeArea(
          child: Center(child: Text('专题不存在', key: Key('section-not-found'))),
        ),
      );
    }
    final resolutionError = _resolutionError;
    if (resolutionError != null) {
      return Scaffold(
        appBar: AppBar(title: Text(_title ?? '专题')),
        body: SafeArea(
          child: Center(
            key: const Key('section-resolution-error'),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 44,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    resolutionError is ApiException
                        ? resolutionError.message
                        : '专题加载失败',
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    key: const Key('section-resolution-retry'),
                    onPressed: _retryResolution,
                    child: const Text('重试'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final controller = _browseController;
    if (controller == null || _code == null) {
      return Scaffold(
        appBar: AppBar(title: Text(_title ?? '专题')),
        body: const SafeArea(
          child: Center(
            child: CircularProgressIndicator(key: Key('section-loading')),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(_title ?? '专题')),
      body: SafeArea(
        child: BrowseProductView(
          prefix: 'section',
          state: controller.state,
          filter: controller.filter,
          onFilterChanged: (value) => unawaited(controller.applyFilter(value)),
          onProductTap: _openProduct,
          onRetryInitial: controller.retryInitial,
          onLoadNext: controller.loadNext,
          onRetryPagination: controller.retryPagination,
          emptyMessage: '该专题暂无商品',
        ),
      ),
    );
  }
}
