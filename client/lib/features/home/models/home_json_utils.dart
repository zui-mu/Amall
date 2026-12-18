import '../../../core/api_exception.dart';

Map<String, dynamic> readJsonObject(dynamic json, String modelName) {
  if (json is! Map) {
    throw ApiException.parsing('$modelName数据必须是对象，实际为 ${json.runtimeType}');
  }
  try {
    return Map<String, dynamic>.from(json);
  } catch (_) {
    throw ApiException.parsing('$modelName数据包含非字符串键');
  }
}

int readRequiredInt(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is int) {
    return value;
  }
  throw ApiException.parsing('字段 $field 必须是整数，实际为 ${value.runtimeType}');
}

int readRequiredPositiveInt(Map<String, dynamic> map, String field) {
  final value = readRequiredInt(map, field);
  if (value <= 0) {
    throw ApiException.parsing('字段 $field 必须是大于 0 的整数，实际为 $value');
  }
  return value;
}

String readRequiredString(
  Map<String, dynamic> map,
  String field, {
  bool allowBlank = false,
}) {
  final value = map[field];
  if (value is! String) {
    throw ApiException.parsing('字段 $field 必须是字符串，实际为 ${value.runtimeType}');
  }
  final trimmed = value.trim();
  if (!allowBlank && trimmed.isEmpty) {
    throw ApiException.parsing('字段 $field 不能为空');
  }
  return trimmed;
}

String readOptionalString(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value == null) {
    return '';
  }
  if (value is String) {
    return value.trim();
  }
  throw ApiException.parsing('字段 $field 必须是字符串，实际为 ${value.runtimeType}');
}

List<dynamic> readRequiredList(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is List) {
    return value;
  }
  throw ApiException.parsing('字段 $field 必须是数组，实际为 ${value.runtimeType}');
}
