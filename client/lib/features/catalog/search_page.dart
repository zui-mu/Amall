import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/api_client.dart';
import 'product.dart';
import 'product_browse_controller.dart';
import 'product_repository.dart';
import 'widgets/browse_product_view.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.keyword, this.productRepository});

  final String? keyword;
  final ProductRepository? productRepository;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final ProductRepository _repository;
  late final ProductBrowseController _browseController;
  late final TextEditingController _textController;
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.productRepository ?? DioProductRepository(DioApiClient());
    final initial = widget.keyword?.trim();
    final initialQuery = initial == null || initial.isEmpty ? null : initial;
    _textController = TextEditingController(text: initialQuery ?? '');
    _textController.addListener(_onTextChanged);
    _browseController = ProductBrowseController(
      repository: _repository,
      filter: ProductFilter(query: initialQuery),
    )..addListener(_onBrowseChanged);
    if (initialQuery != null) {
      _hasSearched = true;
      unawaited(_browseController.loadInitial());
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _browseController.removeListener(_onBrowseChanged);
    _browseController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onBrowseChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _submit() {
    final keyword = _textController.text.trim();
    if (keyword.isEmpty) {
      _clearSearch();
      return;
    }
    FocusScope.of(context).unfocus();
    if (_textController.text != keyword) {
      _textController.value = TextEditingValue(
        text: keyword,
        selection: TextSelection.collapsed(offset: keyword.length),
      );
    }
    setState(() {
      _hasSearched = true;
    });
    unawaited(_browseController.applyFilter(ProductFilter(query: keyword)));
  }

  void _clearSearch() {
    _textController.clear();
    _browseController.clear();
    if (mounted) {
      setState(() {
        _hasSearched = false;
      });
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
    return Scaffold(
      appBar: AppBar(title: const Text('搜索')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('search-input'),
                      controller: _textController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: '搜索商品',
                        isDense: true,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _textController.text.isNotEmpty
                            ? IconButton(
                                key: const Key('search-clear'),
                                tooltip: '清空',
                                onPressed: _clearSearch,
                                icon: const Icon(Icons.clear_rounded),
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const Key('search-submit'),
                    onPressed: _submit,
                    child: const Text('搜索'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _hasSearched
                  ? BrowseProductView(
                      prefix: 'search',
                      state: _browseController.state,
                      filter: _browseController.filter,
                      onFilterChanged: (value) =>
                          unawaited(_browseController.applyFilter(value)),
                      onProductTap: _openProduct,
                      onRetryInitial: _browseController.retryInitial,
                      onLoadNext: _browseController.loadNext,
                      onRetryPagination: _browseController.retryPagination,
                      emptyMessage: '未找到相关商品',
                    )
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_rounded,
                              size: 56,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              '输入关键词开始搜索',
                              key: Key('search-empty-prompt'),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
