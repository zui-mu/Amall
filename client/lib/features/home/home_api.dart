import '../../core/api_client.dart';

class HomeApi {
  HomeApi(this._apiClient);

  static const String bannersPath = '/home/banners';
  static const String categoriesPath = '/categories';
  static const String sectionsPath = '/home/sections';

  final ApiClient _apiClient;

  Future<dynamic> fetchBannersData() => _apiClient.getData(bannersPath);

  Future<dynamic> fetchCategoriesData() => _apiClient.getData(categoriesPath);

  Future<dynamic> fetchSectionsData() => _apiClient.getData(sectionsPath);
}
