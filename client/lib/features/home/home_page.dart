// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/api_client.dart';
import '../../core/api_exception.dart';
import '../catalog/product.dart';
import '../catalog/product_repository.dart';
import 'home_controller.dart';
import 'home_repository.dart';
import 'models/banner_item.dart';
import 'models/category_item.dart';
import 'models/home_section.dart';
import 'widgets/home_banner_carousel.dart';
import 'widgets/home_category_grid.dart';
import 'widgets/home_module_feedback.dart';
import 'widgets/home_more_list.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/home_section_block.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.homeRepository,
    this.productRepository,
    this.active = true,
    this.onSelectCategory,
  });

  final HomeRepository? homeRepository;
  final ProductRepository? productRepository;
  final bool active;
  final ValueChanged<CategoryItem>? onSelectCategory;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const double _loadMoreThreshold = 280;

  late final HomeController _controller;
  late final ScrollController _scrollController;
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey =
      GlobalKey<RefreshIndicatorState>();

  @override
  void initState() {
    super.initState();
    final fallbackClient = DioApiClient();
    _controller = HomeController(
      homeRepository:
          widget.homeRepository ?? DioHomeRepository(fallbackClient),
      productRepository:
          widget.productRepository ?? DioProductRepository(fallbackClient),
    );
    _scrollController = ScrollController()..addListener(_onScroll);
    _controller.addListener(_onControllerChanged);
    _controller.refresh();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  void _onScroll() {
    if (!mounted || !_scrollController.hasClients) {
      return;
    }
    final state = _controller.recommendationState;
    if (!state.hasLoadedOnce ||
        !state.hasMore ||
        state.isLoading ||
        state.isRefreshing ||
        state.hasPaginationError) {
      return;
    }
    final position = _scrollController.position;
    if (!position.hasContentDimensions) {
      return;
    }
    if (position.maxScrollExtent - position.pixels <= _loadMoreThreshold) {
      _controller.loadNext();
    }
  }

  Future<void> _handleManualRefresh() async {
    final result = await _controller.refresh();
    if (!mounted || result.stale) {
      return;
    }
    final message = result.allSucceeded
        ? '首页已刷新'
        : result.anySucceeded
        ? '部分数据刷新失败，已保留旧数据'
        : '刷新失败，请稍后重试';
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message, key: const Key('home-refresh-message')),
        duration: const Duration(seconds: 2),
      ),
    );
    if (result.recommendationsSucceeded && _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _handleRefreshButton() async {
    final indicatorState = _refreshIndicatorKey.currentState;
    if (indicatorState != null) {
      await indicatorState.show();
      return;
    }
    await _handleManualRefresh();
  }

  void _openSearch(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.search);
  }

  void _openProduct(BuildContext context, Product product) {
    Navigator.of(context).pushNamed(
      AppRoutes.product,
      arguments: ProductRouteArguments(product.id),
    );
  }

  void _openSection(BuildContext context, HomeSection section) {
    Navigator.of(context).pushNamed(
      AppRoutes.section,
      arguments: SectionRouteArguments(id: section.id, code: section.code),
    );
  }

  void _openBanner(BuildContext context, BannerItem banner) {
    if (banner.targetType == BannerTargetType.product) {
      Navigator.of(context).pushNamed(
        AppRoutes.product,
        arguments: ProductRouteArguments(banner.targetId),
      );
      return;
    }
    String? sectionCode;
    final sections = _controller.sections.data;
    if (sections != null) {
      for (final section in sections) {
        if (section.id == banner.targetId) {
          sectionCode = section.code;
          break;
        }
      }
    }
    Navigator.of(context).pushNamed(
      AppRoutes.section,
      arguments: SectionRouteArguments(id: banner.targetId, code: sectionCode),
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchTextScale = MediaQuery.textScalerOf(context).scale(1.0);
    final searchHeaderExtent = (40.0 + 20.0 * searchTextScale + 2.0).clamp(
      64.0,
      120.0,
    );
    return RefreshIndicator(
      key: _refreshIndicatorKey,
      onRefresh: _handleManualRefresh,
      child: CustomScrollView(
        key: const Key('home-scroll-view'),
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _HomeSearchHeaderDelegate(
              extent: searchHeaderExtent,
              onTap: () => _openSearch(context),
              onRefresh: _handleRefreshButton,
            ),
          ),
          ..._bannerSlivers(context, _controller.banners),
          ..._categorySlivers(context, _controller.categories),
          ..._sectionSlivers(context, _controller.sections),
          HomeMoreList(
            key: const Key('home-more-list'),
            state: _controller.recommendationState,
            onProductTap: (product) => _openProduct(context, product),
            onRetryInitial: _controller.loadRecommendations,
            onLoadNext: _controller.loadNext,
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  List<Widget> _bannerSlivers(
    BuildContext context,
    HomeLoadState<List<BannerItem>> state,
  ) {
    switch (state.status) {
      case HomeLoadStatus.loading:
        return const [
          SliverToBoxAdapter(
            child: HomeModuleFeedback(
              key: Key('banners-loading'),
              loading: true,
            ),
          ),
        ];
      case HomeLoadStatus.failure:
        return [
          SliverToBoxAdapter(
            child: HomeModuleFeedback(
              key: const Key('banners-error'),
              icon: Icons.error_outline_rounded,
              message: _errorMessage('轮播加载失败', state.error),
              onRetry: _controller.loadBanners,
              retryKey: const Key('banners-retry'),
            ),
          ),
        ];
      case HomeLoadStatus.success:
        final banners = state.data ?? const <BannerItem>[];
        if (banners.isEmpty) {
          return const [
            SliverToBoxAdapter(
              child: HomeModuleFeedback(
                key: Key('banners-empty'),
                icon: Icons.view_carousel_outlined,
                message: '暂无轮播',
              ),
            ),
          ];
        }
        return [
          SliverToBoxAdapter(
            child: HomeBannerCarousel(
              key: const Key('home-banner-carousel'),
              banners: banners,
              active: widget.active,
              onBannerTap: (banner) => _openBanner(context, banner),
            ),
          ),
        ];
    }
  }

  List<Widget> _categorySlivers(
    BuildContext context,
    HomeLoadState<List<CategoryItem>> state,
  ) {
    switch (state.status) {
      case HomeLoadStatus.loading:
        return const [
          SliverToBoxAdapter(
            child: HomeModuleFeedback(
              key: Key('categories-loading'),
              loading: true,
            ),
          ),
        ];
      case HomeLoadStatus.failure:
        return [
          SliverToBoxAdapter(
            child: HomeModuleFeedback(
              key: const Key('categories-error'),
              icon: Icons.error_outline_rounded,
              message: _errorMessage('分类加载失败', state.error),
              onRetry: _controller.loadCategories,
              retryKey: const Key('categories-retry'),
            ),
          ),
        ];
      case HomeLoadStatus.success:
        final categories = state.data ?? const <CategoryItem>[];
        if (categories.isEmpty) {
          return const [
            SliverToBoxAdapter(
              child: HomeModuleFeedback(
                key: Key('categories-empty'),
                icon: Icons.category_outlined,
                message: '暂无分类',
              ),
            ),
          ];
        }
        return [
          SliverToBoxAdapter(
            child: HomeCategoryGrid(
              categories: categories,
              onCategoryTap: (category) =>
                  widget.onSelectCategory?.call(category),
            ),
          ),
        ];
    }
  }

  List<Widget> _sectionSlivers(
    BuildContext context,
    HomeLoadState<List<HomeSection>> state,
  ) {
    switch (state.status) {
      case HomeLoadStatus.loading:
        return const [
          SliverToBoxAdapter(
            child: HomeModuleFeedback(
              key: Key('sections-loading'),
              loading: true,
            ),
          ),
        ];
      case HomeLoadStatus.failure:
        return [
          SliverToBoxAdapter(
            child: HomeModuleFeedback(
              key: const Key('sections-error'),
              icon: Icons.error_outline_rounded,
              message: _errorMessage('专题加载失败', state.error),
              onRetry: _controller.loadSections,
              retryKey: const Key('sections-retry'),
            ),
          ),
        ];
      case HomeLoadStatus.success:
        final sections = state.data ?? const <HomeSection>[];
        if (sections.isEmpty) {
          return const [
            SliverToBoxAdapter(
              child: HomeModuleFeedback(
                key: Key('sections-empty'),
                icon: Icons.card_giftcard_outlined,
                message: '暂无推荐专题',
              ),
            ),
          ];
        }
        return [
          for (final section in sections)
            SliverToBoxAdapter(
              child: HomeSectionBlock(
                key: Key('home-section-${section.code}'),
                section: section,
                onProductTap: (product) => _openProduct(context, product),
                onViewAll: () => _openSection(context, section),
              ),
            ),
        ];
    }
  }

  String _errorMessage(String fallback, Object? error) {
    if (error is ApiException) {
      return '$fallback：${error.message}';
    }
    return fallback;
  }
}

class _HomeSearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _HomeSearchHeaderDelegate({
    required this.extent,
    required this.onTap,
    required this.onRefresh,
  });

  final double extent;
  final VoidCallback onTap;
  final VoidCallback onRefresh;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox(
      height: extent,
      width: double.infinity,
      child: ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: HomeSearchBar(onTap: onTap, onRefresh: onRefresh),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _HomeSearchHeaderDelegate oldDelegate) {
    return oldDelegate.extent != extent ||
        oldDelegate.onTap != onTap ||
        oldDelegate.onRefresh != onRefresh;
  }
}
