import '../../core/api_client.dart';
import '../../core/api_exception.dart';
import 'home_api.dart';
import 'models/banner_item.dart';
import 'models/category_item.dart';
import 'models/home_section.dart';

abstract interface class HomeRepository {
  Future<List<BannerItem>> fetchBanners();

  Future<List<CategoryItem>> fetchCategories();

  Future<List<HomeSection>> fetchSections();
}

class DioHomeRepository implements HomeRepository {
  DioHomeRepository(ApiClient apiClient) : _api = HomeApi(apiClient);

  final HomeApi _api;

  @override
  Future<List<BannerItem>> fetchBanners() async {
    final data = await _api.fetchBannersData();
    return _parseList(data, BannerItem.fromJson);
  }

  @override
  Future<List<CategoryItem>> fetchCategories() async {
    final data = await _api.fetchCategoriesData();
    return _parseList(data, CategoryItem.fromJson);
  }

  @override
  Future<List<HomeSection>> fetchSections() async {
    final data = await _api.fetchSectionsData();
    return _parseList(data, HomeSection.fromJson);
  }

  List<T> _parseList<T>(
    dynamic data,
    T Function(dynamic itemJson) itemFromJson,
  ) {
    if (data is! List) {
      throw ApiException.parsing('响应字段 data 必须是数组，实际为 ${data.runtimeType}');
    }
    final items = <T>[];
    for (var index = 0; index < data.length; index++) {
      try {
        items.add(itemFromJson(data[index]));
      } on ApiException {
        rethrow;
      } catch (error) {
        throw ApiException.parsing('响应字段 data[$index] 解析失败：$error');
      }
    }
    return List<T>.unmodifiable(items);
  }
}
