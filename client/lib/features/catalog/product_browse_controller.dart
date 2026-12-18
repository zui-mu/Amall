import 'package:flutter/foundation.dart';

import 'product.dart';
import 'product_repository.dart';

class ProductBrowseState {
  const ProductBrowseState({
    this.items = const <Product>[],
    this.loadedPage = 0,
    this.pageSize = 10,
    this.total = 0,
    this.hasMore = false,
    this.isLoading = false,
    this.hasLoadedOnce = false,
    this.error,
    this.paginationError,
  });

  const ProductBrowseState.loading({this.pageSize = 10})
    : items = const <Product>[],
      loadedPage = 0,
      total = 0,
      hasMore = false,
      isLoading = true,
      hasLoadedOnce = false,
      error = null,
      paginationError = null;

  final List<Product> items;
  final int loadedPage;
  final int pageSize;
  final int total;
  final bool hasMore;
  final bool isLoading;
  final bool hasLoadedOnce;
  final Object? error;
  final Object? paginationError;

  bool get isInitialLoading => isLoading && !hasLoadedOnce && error == null;
  bool get hasInitialError => !hasLoadedOnce && !isLoading && error != null;
  bool get hasPaginationError => paginationError != null;

  ProductBrowseState copyWith({
    List<Product>? items,
    int? loadedPage,
    int? pageSize,
    int? total,
    bool? hasMore,
    bool? isLoading,
    bool? hasLoadedOnce,
    Object? error = _unchanged,
    Object? paginationError = _unchanged,
  }) {
    return ProductBrowseState(
      items: items ?? this.items,
      loadedPage: loadedPage ?? this.loadedPage,
      pageSize: pageSize ?? this.pageSize,
      total: total ?? this.total,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      hasLoadedOnce: hasLoadedOnce ?? this.hasLoadedOnce,
      error: identical(error, _unchanged) ? this.error : error,
      paginationError: identical(paginationError, _unchanged)
          ? this.paginationError
          : paginationError,
    );
  }
}

const Object _unchanged = Object();

class ProductBrowseController extends ChangeNotifier {
  ProductBrowseController({
    required this.repository,
    required this.filter,
    this.pageSize = 10,
  }) : _state = ProductBrowseState(pageSize: pageSize);

  final ProductRepository repository;
  final int pageSize;

  ProductFilter filter;
  ProductBrowseState _state;
  int _generation = 0;
  bool _disposed = false;

  ProductBrowseState get state => _state;
  bool get isDisposed => _disposed;

  Future<void> loadInitial() {
    return _loadFirstPage(resetItems: true);
  }

  Future<void> refresh() {
    return _loadFirstPage(resetItems: true);
  }

  Future<void> applyFilter(ProductFilter value) {
    filter = value;
    return _loadFirstPage(resetItems: true);
  }

  Future<void> retryInitial() {
    return _loadFirstPage(resetItems: true);
  }

  void clear() {
    _generation++;
    if (_disposed) {
      return;
    }
    _state = ProductBrowseState(pageSize: pageSize);
    notifyListeners();
  }

  Future<void> _loadFirstPage({required bool resetItems}) async {
    if (_disposed) {
      return;
    }
    final generation = ++_generation;
    _state = ProductBrowseState.loading(pageSize: pageSize);
    notifyListeners();
    try {
      final result = await repository.fetchPage(
        page: 1,
        size: pageSize,
        section: filter.section,
        query: filter.query,
        categoryId: filter.categoryId,
        sort: filter.sort,
        minPriceCent: filter.minPriceCent,
        maxPriceCent: filter.maxPriceCent,
      );
      if (_disposed || generation != _generation) {
        return;
      }
      _state = ProductBrowseState(
        items: _dedupe(result.items),
        loadedPage: result.page,
        pageSize: result.size,
        total: result.total,
        hasMore: result.hasMore,
        isLoading: false,
        hasLoadedOnce: true,
      );
      notifyListeners();
    } catch (error) {
      if (_disposed || generation != _generation) {
        return;
      }
      _state = ProductBrowseState(
        pageSize: pageSize,
        isLoading: false,
        hasLoadedOnce: false,
        error: error,
      );
      notifyListeners();
    }
  }

  Future<void> loadNext() {
    return _loadNextPage(allowRetry: false);
  }

  Future<void> retryPagination() {
    return _loadNextPage(allowRetry: true);
  }

  Future<void> _loadNextPage({required bool allowRetry}) async {
    final current = _state;
    if (_disposed ||
        !current.hasLoadedOnce ||
        !current.hasMore ||
        current.isLoading ||
        (current.hasPaginationError && !allowRetry)) {
      return;
    }
    final generation = _generation;
    final nextPage = current.loadedPage + 1;
    _state = current.copyWith(isLoading: true, paginationError: null);
    notifyListeners();
    try {
      final result = await repository.fetchPage(
        page: nextPage,
        size: pageSize,
        section: filter.section,
        query: filter.query,
        categoryId: filter.categoryId,
        sort: filter.sort,
        minPriceCent: filter.minPriceCent,
        maxPriceCent: filter.maxPriceCent,
      );
      if (_disposed || generation != _generation) {
        return;
      }
      _state = _state.copyWith(
        items: _dedupe([..._state.items, ...result.items]),
        loadedPage: nextPage,
        pageSize: result.size,
        total: result.total,
        hasMore: result.hasMore,
        isLoading: false,
        paginationError: null,
      );
      notifyListeners();
    } catch (error) {
      if (_disposed || generation != _generation) {
        return;
      }
      _state = _state.copyWith(isLoading: false, paginationError: error);
      notifyListeners();
    }
  }

  List<Product> _dedupe(List<Product> items) {
    final seen = <int>{};
    final result = <Product>[];
    for (final item in items) {
      if (seen.add(item.id)) {
        result.add(item);
      }
    }
    return List<Product>.unmodifiable(result);
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
