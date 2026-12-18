enum ApiErrorType { network, timeout, http, business, parsing }

class ApiException implements Exception {
  const ApiException(this.type, this.message, {this.statusCode, this.code});

  factory ApiException.parsing(String message) {
    return ApiException(ApiErrorType.parsing, message);
  }

  final ApiErrorType type;
  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() {
    return 'ApiException(${type.name}, statusCode: $statusCode, code: $code): $message';
  }
}
