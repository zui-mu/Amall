import '../../core/api_exception.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.account,
    required this.nickname,
    required this.avatarUrl,
  });

  factory AuthUser.fromJson(dynamic json) {
    if (json is! Map) {
      throw ApiException.parsing('用户数据必须是对象，实际为 ${json.runtimeType}');
    }
    final map = Map<String, dynamic>.from(json);
    return AuthUser(
      id: _readInt(map, 'id'),
      account: _readString(map, 'account'),
      nickname: _readString(map, 'nickname'),
      avatarUrl: _readOptionalString(map, 'avatarUrl'),
    );
  }

  final int id;
  final String account;
  final String nickname;
  final String avatarUrl;
}

class AuthLoginResult {
  const AuthLoginResult({this.token, required this.user});

  final String? token;
  final AuthUser user;
}

int _readInt(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is int) return value;
  throw ApiException.parsing('字段 $field 必须是整数，实际为 ${value.runtimeType}');
}

String _readString(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value is String) return value;
  throw ApiException.parsing('字段 $field 必须是字符串，实际为 ${value.runtimeType}');
}

String _readOptionalString(Map<String, dynamic> map, String field) {
  final value = map[field];
  if (value == null) return '';
  if (value is String) return value.trim();
  throw ApiException.parsing('字段 $field 必须是字符串，实际为 ${value.runtimeType}');
}
