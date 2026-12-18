import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/api_exception.dart';
import '../home/home_repository.dart';
import '../home/models/category_item.dart';
import 'product.dart';
import 'product_browse_controller.dart';
import 'product_repository.dart';
import 'widgets/browse_product_view.dart';
import '../../app/routes.dart';

class CategoryPage extends StatefulWidget {
  const CategoryPage({
    super.key,
    this.selectedCategoryId,
    this.homeRepository,
    this.productRepository,
    this.onCategorySelected,
  });

  final int? selectedCategoryId;
  final HomeRepository? homeRepository;
  final ProductRepository? productRepository;
  final ValueChanged<int>? onCategorySelected;

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  late final HomeRepository _homeRepository;
  late final ProductRepository _productRepository;
  ProductBrowseController? _browseController;
  List<CategoryItem> _categories = const <CategoryItem>[];
  bool _categoriesLoading = true;
  Object? _categoriesError;
  int? _selectedCategoryId;
  int _categoriesGeneration = 0;

  @override
  void initState() {
    super.initState();
    final client = DioApiClient();
    _homeRepository = widget.homeRepository ?? DioHomeRepository(client);
    _productRepository =
        widget.productRepository ?? DioProductRepository(client);
    _loadCategories();
  }

  @override
  void didUpdateWidget(covariant CategoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newId = widget.selectedCategoryId;
    if (newId != null &&
        newId != oldWidget.selectedCategoryId &&
        newId != _selectedCategoryId &&
        _categories.any((category) => category.id == newId)) {
      _selectCategory(newId);
    }
  }

  @override
  void dispose() {
    _categoriesGeneration++;
    _disposeBrowseController();
    super.dispose();
  }

  void _disposeBrowseController() {
    final controller = _browseController;
    if (controller != null) {
      controller.removeListener(_onBrowseChanged);
      controller.dispose();
      _browseController = null;
    }
  }

  Future<void> _loadCategories() async {
    final generation = ++_categoriesGeneration;
    try {
      final categories = await _homeRepository.fetchCategories();
      if (!mounted || generation != _categoriesGeneration) {
        return;
      }
      if (categories.isEmpty) {
        _disposeBrowseController();
        setState(() {
          _categories = const <CategoryItem>[];
          _categoriesLoading = false;
          _categoriesError = null;
          _selectedCategoryId = null;
        });
        return;
      }
      final preferred = widget.selectedCategoryId;
      final chosenId =
          preferred != null &&
              categories.any((category) => category.id == preferred)
          ? preferred
          : categories.first.id;
      _disposeBrowseController();
      final controller = ProductBrowseController(
        repository: _productRepository,
        filter: ProductFilter(categoryId: chosenId),
      )..addListener(_onBrowseChanged);
      _browseController = controller;
      setState(() {
        _categories = categories;
        _categoriesLoading = false;
        _categoriesError = null;
        _selectedCategoryId = chosenId;
      });
      unawaited(controller.loadInitial());
    } catch (error) {
      if (!mounted || generation != _categoriesGeneration) {
        return;
      }
      setState(() {
        _categoriesLoading = false;
        _categoriesError = error;
      });
    }
  }

  void _retryCategories() {
    setState(() {
      _categoriesLoading = true;
      _categoriesError = null;
    });
    _loadCategories();
  }

  void _onBrowseChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _selectCategory(int id, {bool notifyParent = false}) {
    final controller = _browseController;
    if (controller == null || id == _selectedCategoryId) {
      return;
    }
    setState(() {
      _selectedCategoryId = id;
    });
    unawaited(controller.applyFilter(ProductFilter(categoryId: id)));
    if (notifyParent) {
      widget.onCategorySelected?.call(id);
    }
  }

  void _openProduct(Product product) {
    Navigator.of(context).pushNamed(
      AppRoutes.product,
      arguments: ProductRouteArguments(product.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_categoriesLoading) {
      return const Center(
        child: CircularProgressIndicator(key: Key('category-list-loading')),
      );
    }
    final error = _categoriesError;
    if (error != null) {
      return Center(
        key: const Key('category-list-error'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.category_outlined, size: 44),
              const SizedBox(height: 10),
              Text(error is ApiException ? error.message : '分类加载失败'),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('category-list-retry'),
                onPressed: _retryCategories,
                child: const Text('重试'),
              ),
            ],
          ),
        ),
      );
    }
    if (_categories.isEmpty) {
      const empty = Center(
        key: Key('category-list-empty'),
        child: Text('暂无分类'),
      );
      return empty;
    }
    final controller = _browseController;
    if (controller == null) {
      return const Center(
        child: CircularProgressIndicator(key: Key('category-products-loading')),
      );
    }
    return Row(
      key: const Key('category-page'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 92,
          child: ListView.separated(
            key: const Key('category-sidebar'),
            itemCount: _categories.length,
            separatorBuilder: (context, index) =>
                const Divider(height: 1, thickness: 0.5),
            itemBuilder: (context, index) {
              final category = _categories[index];
              return _CategorySideItem(
                category: category,
                selected: category.id == _selectedCategoryId,
                onTap: () => _selectCategory(category.id, notifyParent: true),
              );
            },
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: BrowseProductView(
            prefix: 'category-products',
            state: controller.state,
            filter: controller.filter,
            onFilterChanged: (value) => unawaited(controller.applyFilter(value)),
            onProductTap: _openProduct,
            onRetryInitial: controller.retryInitial,
            onLoadNext: controller.loadNext,
            onRetryPagination: controller.retryPagination,
            emptyMessage: '该分类暂无商品',
          ),
        ),
      ],
    );
  }
}

class _CategorySideItem extends StatelessWidget {
  const _CategorySideItem({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final CategoryItem category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.surface,
      child: InkWell(
        key: Key('category-side-item-${category.id}'),
        onTap: onTap,
        child: Container(
          key: Key(
            selected
                ? 'category-side-selected-${category.id}'
                : 'category-side-unselected-${category.id}',
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
          alignment: Alignment.center,
          child: Text(
            category.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected
                  ? theme.colorScheme.onPrimaryContainer
                  : theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
