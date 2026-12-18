import 'home_json_utils.dart';

class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.iconUrl,
    required this.sortOrder,
  });

  factory CategoryItem.fromJson(dynamic json) {
    final map = readJsonObject(json, '分类');
    return CategoryItem(
      id: readRequiredPositiveInt(map, 'id'),
      name: readRequiredString(map, 'name'),
      iconUrl: readOptionalString(map, 'iconUrl'),
      sortOrder: readRequiredInt(map, 'sortOrder'),
    );
  }

  final int id;
  final String name;
  final String iconUrl;
  final int sortOrder;
}
