import 'package:flutter/foundation.dart';

import '../../core/page_result.dart';
import '../catalog/product.dart';
import '../catalog/product_repository.dart';
import 'home_repository.dart';
import 'models/banner_item.dart';
import 'models/category_item.dart';
import 'models/home_section.dart';

enum HomeLoadStatus { loading, success, failure }

class HomeLoadState<T> {
  const HomeLoadState.loading()
    : status = HomeLoadStatus.loading,
      data = null,
      error = null;

  const HomeLoadState.success(T value)
    : status = HomeLoadStatus.success,
      data = value,
      error = null;

  const HomeLoadState.failure(Object value)
    : status = HomeLoadStatus.failure,
      data = null,
      error = value;

  final HomeLoadStatus status;
  final T? data;
  final Object? error;

  bool get isLoading => status == HomeLoadStatus.loading;
  bool get isSuccess => status == HomeLoadStatus.success;
  bool get isFailure => status == HomeLoadStatus.failure;
}

class HomeRecommendationState {
  const HomeRecommendationState({
    this.items = const <Product>[],
    this.loadedPage = 0,
    this.pageSize = 10,
    this.total = 0,
    this.hasMore = false,
    this.isLoading = false,
    this.hasLoadedOnce = false,
    this.error,
    this.paginationError,
    this.isRefreshing = false,
    this.requestGeneration = 0,
  });

  const HomeRecommendationState.initial() : this(isLoading: true);

  final List<Product> items;
  final int loadedPage;
  final int pageSize;
  final int total;
  final bool hasMore;
  final bool isLoading;
  final bool hasLoadedOnce;
  final Object? error;
  final Object? paginationError;
  final bool isRefreshing;
  final int requestGeneration;

  int get currentPage => loadedPage;
  bool get isInitialLoading => isLoading && !hasLoadedOnce && error == null;
  bool get hasInitialError => !hasLoadedOnce && !isLoading && error != null;
  bool get hasPaginationError => paginationError != null;

  HomeRecommendationState copyWith({
    List<Product>? items,
    int? loadedPage,
    int? pageSize,
    int? total,
    bool? hasMore,
    bool? isLoading,
    bool? hasLoadedOnce,
    Object? error = _unchanged,
    Object? paginationError = _unchanged,
    bool? isRefreshing,
    int? requestGeneration,
  }) {
    return HomeRecommendationState(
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
      isRefreshing: isRefreshing ?? this.isRefreshing,
      requestGeneration: requestGeneration ?? this.requestGeneration,
    );
  }
}

const Object _unchanged = Object();

class HomeRefreshResult {
  const HomeRefreshResult({
    required this.bannersSucceeded,
    required this.categoriesSucceeded,
    required this.sectionsSucceeded,
    required this.recommendationsSucceeded,
    required this.stale,
  });

  final bool bannersSucceeded;
  final bool categoriesSucceeded;
  final bool sectionsSucceeded;
  final bool recommendationsSucceeded;
  final bool stale;

  bool get allSucceeded =>
      bannersSucceeded &&
      categoriesSucceeded &&
      sectionsSucceeded &&
      recommendationsSucceeded;

  bool get anySucceeded =>
      bannersSucceeded ||
      categoriesSucceeded ||
      sectionsSucceeded ||
      recommendationsSucceeded;
}

class HomeController extends ChangeNotifier {
  HomeController({
    required this.homeRepository,
    required this.productRepository,
  });

  static const int recommendationPageSize = 10;
  static const String recommendationSection = 'recommend';

  final HomeRepository homeRepository;
  final ProductRepository productRepository;

  HomeLoadState<List<BannerItem>> banners =
      const HomeLoadState<List<BannerItem>>.loading();
  HomeLoadState<List<CategoryItem>> categories =
      const HomeLoadState<List<CategoryItem>>.loading();
  HomeLoadState<List<HomeSection>> sections =
      const HomeLoadState<List<HomeSection>>.loading();
  HomeRecommendationState recommendationState =
      const HomeRecommendationState.initial();

  int _bannersGeneration = 0;
  int _categoriesGeneration = 0;
  int _sectionsGeneration = 0;
  int _recommendationGeneration = 0;
  bool _disposed = false;

  bool get isDisposed => _disposed;

  HomeLoadState<PageResult<Product>> get recommendations {
    final state = recommendationState;
    if (!state.hasLoadedOnce) {
      if (!state.isLoading && !state.isRefreshing && state.error != null) {
        return HomeLoadState<PageResult<Product>>.failure(state.error!);
      }
      return const HomeLoadState<PageResult<Product>>.loading();
    }
    return HomeLoadState<PageResult<Product>>.success(
      PageResult<Product>(
        items: state.items,
        page: state.loadedPage == 0 ? 1 : state.loadedPage,
        size: state.pageSize,
        total: state.total,
        hasMore: state.hasMore,
      ),
    );
  }

  Future<void> loadAll() async {
    await refresh();
  }

  Future<HomeRefreshResult> refresh() async {
    final bannersToken = ++_bannersGeneration;
    final categoriesToken = ++_categoriesGeneration;
    final sectionsToken = ++_sectionsGeneration;
    final recommendationsToken = ++_recommendationGeneration;
    final results = await Future.wait<bool>([
      _performRefreshBanners(bannersToken),
      _performRefreshCategories(categoriesToken),
      _performRefreshSections(sectionsToken),
      _performRefreshRecommendations(recommendationsToken),
    ]);
    final stale =
        _disposed ||
        bannersToken != _bannersGeneration ||
        categoriesToken != _categoriesGeneration ||
        sectionsToken != _sectionsGeneration ||
        recommendationsToken != _recommendationGeneration;
    return HomeRefreshResult(
      bannersSucceeded: results[0],
      categoriesSucceeded: results[1],
      sectionsSucceeded: results[2],
      recommendationsSucceeded: results[3],
      stale: stale,
    );
  }

  Future<void> loadBanners() async {
    final token = ++_bannersGeneration;
    await _performRefreshBanners(token);
  }

  Future<void> loadCategories() async {
    final token = ++_categoriesGeneration;
    await _performRefreshCategories(token);
  }

  Future<void> loadSections() async {
    final token = ++_sectionsGeneration;
    await _performRefreshSections(token);
  }

  Future<void> loadRecommendations() async {
    final token = ++_recommendationGeneration;
    await _performRefreshRecommendations(token);
  }

  Future<bool> _performRefreshBanners(int token) async {
    final previous = banners;
    if (!previous.isSuccess) {
      _setBanners(const HomeLoadState<List<BannerItem>>.loading());
    }
    try {
      final data = await homeRepository.fetchBanners();
      if (_disposed || token != _bannersGeneration) {
        return false;
      }
      _setBanners(HomeLoadState<List<BannerItem>>.success(data));
      return true;
    } catch (error) {
      if (_disposed || token != _bannersGeneration) {
        return false;
      }
      if (!previous.isSuccess) {
        _setBanners(HomeLoadState<List<BannerItem>>.failure(error));
      }
      return false;
    }
  }

  Future<bool> _performRefreshCategories(int token) async {
    final previous = categories;
    if (!previous.isSuccess) {
      _setCategories(const HomeLoadState<List<CategoryItem>>.loading());
    }
    try {
      final data = await homeRepository.fetchCategories();
      if (_disposed || token != _categoriesGeneration) {
        return false;
      }
      _setCategories(HomeLoadState<List<CategoryItem>>.success(data));
      return true;
    } catch (error) {
      if (_disposed || token != _categoriesGeneration) {
        return false;
      }
      if (!previous.isSuccess) {
        _setCategories(HomeLoadState<List<CategoryItem>>.failure(error));
      }
      return false;
    }
  }

  Future<bool> _performRefreshSections(int token) async {
    final previous = sections;
    if (!previous.isSuccess) {
      _setSections(const HomeLoadState<List<HomeSection>>.loading());
    }
    try {
      final data = await homeRepository.fetchSections();
      if (_disposed || token != _sectionsGeneration) {
        return false;
      }
      _setSections(HomeLoadState<List<HomeSection>>.success(data));
      return true;
    } catch (error) {
      if (_disposed || token != _sectionsGeneration) {
        return false;
      }
      if (!previous.isSuccess) {
        _setSections(HomeLoadState<List<HomeSection>>.failure(error));
      }
      return false;
    }
  }

  Future<bool> _performRefreshRecommendations(int token) async {
    final previous = recommendationState;
    final isInitial = !previous.hasLoadedOnce;
    _setRecommendationState(
      previous.copyWith(
        isLoading: isInitial,
        isRefreshing: true,
        error: null,
        requestGeneration: token,
      ),
    );
    try {
      final data = await productRepository.fetchPage(
        page: 1,
        size: recommendationPageSize,
        section: recommendationSection,
      );
      if (_disposed || token != _recommendationGeneration) {
        return false;
      }
      _setRecommendationState(
        HomeRecommendationState(
          items: _uniqueItems(data.items),
          loadedPage: 1,
          pageSize: recommendationPageSize,
          total: data.total,
          hasMore: data.hasMore,
          isLoading: false,
          hasLoadedOnce: true,
          paginationError: null,
          isRefreshing: false,
          requestGeneration: token,
        ),
      );
      return true;
    } catch (error) {
      if (_disposed || token != _recommendationGeneration) {
        return false;
      }
      if (previous.hasLoadedOnce) {
        _setRecommendationState(
          previous.copyWith(
            isLoading: false,
            isRefreshing: false,
            requestGeneration: token,
          ),
        );
      } else {
        _setRecommendationState(
          previous.copyWith(
            isLoading: false,
            hasLoadedOnce: false,
            error: error,
            isRefreshing: false,
            requestGeneration: token,
          ),
        );
      }
      return false;
    }
  }

  Future<void> loadNext() async {
    final current = recommendationState;
    if (_disposed ||
        current.isLoading ||
        current.isRefreshing ||
        !current.hasLoadedOnce ||
        !current.hasMore ||
        current.items.isEmpty) {
      return;
    }
    final nextPage = current.loadedPage + 1;
    final generation = current.requestGeneration;
    _setRecommendationState(
      current.copyWith(
        isLoading: true,
        paginationError: null,
        requestGeneration: generation,
      ),
    );
    try {
      final data = await productRepository.fetchPage(
        page: nextPage,
        size: recommendationPageSize,
        section: recommendationSection,
      );
      if (_disposed || generation != _recommendationGeneration) {
        return;
      }
      _setRecommendationState(
        recommendationState.copyWith(
          items: _uniqueItems([...current.items, ...data.items]),
          loadedPage: nextPage,
          pageSize: recommendationPageSize,
          total: data.total,
          hasMore: data.hasMore,
          isLoading: false,
          hasLoadedOnce: true,
          paginationError: null,
          isRefreshing: false,
          requestGeneration: generation,
        ),
      );
    } catch (error) {
      if (_disposed || generation != _recommendationGeneration) {
        return;
      }
      _setRecommendationState(
        recommendationState.copyWith(
          isLoading: false,
          paginationError: error,
          requestGeneration: generation,
        ),
      );
    }
  }

  List<Product> _uniqueItems(List<Product> products) {
    final seen = <int>{};
    final result = <Product>[];
    for (final product in products) {
      if (seen.add(product.id)) {
        result.add(product);
      }
    }
    return List<Product>.unmodifiable(result);
  }

  void _setBanners(HomeLoadState<List<BannerItem>> state) {
    if (_disposed) {
      return;
    }
    banners = state;
    notifyListeners();
  }

  void _setCategories(HomeLoadState<List<CategoryItem>> state) {
    if (_disposed) {
      return;
    }
    categories = state;
    notifyListeners();
  }

  void _setSections(HomeLoadState<List<HomeSection>> state) {
    if (_disposed) {
      return;
    }
    sections = state;
    notifyListeners();
  }

  void _setRecommendationState(HomeRecommendationState state) {
    if (_disposed) {
      return;
    }
    recommendationState = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
