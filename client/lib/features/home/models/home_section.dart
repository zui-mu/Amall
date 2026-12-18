import '../../../core/api_exception.dart';
import '../../catalog/product.dart';
import 'home_json_utils.dart';

class HomeSection {
  const HomeSection({
    required this.id,
    required this.code,
    required this.name,
    required this.sortOrder,
    required this.products,
  });

  factory HomeSection.fromJson(dynamic json) {
    final map = readJsonObject(json, '专题');
    final rawProducts = readRequiredList(map, 'products');
    final products = <Product>[];
    for (var index = 0; index < rawProducts.length; index++) {
      try {
        products.add(Product.fromJson(rawProducts[index]));
      } on ApiException {
        rethrow;
      } catch (error) {
        throw ApiException.parsing('字段 products[$index] 解析失败：$error');
      }
    }
    return HomeSection(
      id: readRequiredPositiveInt(map, 'id'),
      code: readRequiredString(map, 'code'),
      name: readRequiredString(map, 'name'),
      sortOrder: readRequiredInt(map, 'sortOrder'),
      products: List<Product>.unmodifiable(products),
    );
  }

  final int id;
  final String code;
  final String name;
  final int sortOrder;
  final List<Product> products;
}
