import 'api_exception.dart';

class PageResult<T> {
  const PageResult({
    required this.items,
    required this.page,
    required this.size,
    required this.total,
    required this.hasMore,
  });

  factory PageResult.fromJson(
    dynamic json,
    T Function(dynamic itemJson) itemFromJson,
  ) {
    if (json is! Map) {
      throw ApiException.parsing('分页数据必须是对象，实际为 ${json.runtimeType}');
    }
    final map = Map<String, dynamic>.from(json);
    final itemsRaw = map['items'];
    if (itemsRaw is! List) {
      throw ApiException.parsing('字段 items 必须是数组，实际为 ${itemsRaw.runtimeType}');
    }
    final items = <T>[];
    for (var index = 0; index < itemsRaw.length; index++) {
      try {
        items.add(itemFromJson(itemsRaw[index]));
      } on ApiException {
        rethrow;
      } catch (error) {
        throw ApiException.parsing('字段 items[$index] 解析失败：$error');
      }
    }
    return PageResult<T>(
      items: List<T>.unmodifiable(items),
      page: _readInt(map, 'page'),
      size: _readInt(map, 'size'),
      total: _readInt(map, 'total'),
      hasMore: _readBool(map, 'hasMore'),
    );
  }

  final List<T> items;
  final int page;
  final int size;
  final int total;
  final bool hasMore;
}

int _readInt(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is int) {
    return value;
  }
  throw ApiException.parsing('字段 $field 必须是整数，实际为 ${value.runtimeType}');
}

bool _readBool(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is bool) {
    return value;
  }
  throw ApiException.parsing('字段 $field 必须是布尔值，实际为 ${value.runtimeType}');
}
