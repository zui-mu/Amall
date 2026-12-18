import '../../core/api_client.dart';
import '../../core/page_result.dart';
import 'product.dart';

class ProductFilter {
  const ProductFilter({
    this.query,
    this.categoryId,
    this.section,
    this.sort,
    this.minPriceCent,
    this.maxPriceCent,
  });

  final String? query;
  final int? categoryId;
  final String? section;
  final String? sort;
  final int? minPriceCent;
  final int? maxPriceCent;

  @override
  bool operator ==(Object other) {
    return other is ProductFilter &&
        other.query == query &&
        other.categoryId == categoryId &&
        other.section == section &&
        other.sort == sort &&
        other.minPriceCent == minPriceCent &&
        other.maxPriceCent == maxPriceCent;
  }

  @override
  int get hashCode => Object.hash(
    query,
    categoryId,
    section,
    sort,
    minPriceCent,
    maxPriceCent,
  );
}

abstract interface class ProductRepository {
  Future<PageResult<Product>> fetchPage({
    int page = 1,
    int size = 10,
    String? section,
    String? query,
    int? categoryId,
    String? sort,
    int? minPriceCent,
    int? maxPriceCent,
  });

  Future<ProductDetail> fetchDetail(int id);
}

class DioProductRepository implements ProductRepository {
  DioProductRepository(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<PageResult<Product>> fetchPage({
    int page = 1,
    int size = 10,
    String? section,
    String? query,
    int? categoryId,
    String? sort,
    int? minPriceCent,
    int? maxPriceCent,
  }) async {
    final queryParameters = <String, dynamic>{'page': page, 'size': size};
    final normalizedSection = section?.trim();
    if (normalizedSection != null && normalizedSection.isNotEmpty) {
      queryParameters['section'] = normalizedSection;
    }
    final normalizedQuery = query?.trim();
    if (normalizedQuery != null && normalizedQuery.isNotEmpty) {
      queryParameters['query'] = normalizedQuery;
    }
    if (categoryId != null) {
      queryParameters['categoryId'] = categoryId;
    }
    final normalizedSort = sort?.trim();
    if (normalizedSort != null && normalizedSort.isNotEmpty) {
      queryParameters['sort'] = normalizedSort;
    }
    if (minPriceCent != null) {
      queryParameters['minPriceCent'] = minPriceCent;
    }
    if (maxPriceCent != null) {
      queryParameters['maxPriceCent'] = maxPriceCent;
    }
    final data = await _apiClient.getData(
      '/products',
      queryParameters: queryParameters,
    );
    return PageResult.fromJson(data, Product.fromJson);
  }

  @override
  Future<ProductDetail> fetchDetail(int id) async {
    final data = await _apiClient.getData('/products/$id');
    return ProductDetail.fromJson(data);
  }
}
