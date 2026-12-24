import 'dart:convert';

enum ApiErrorKind {
  network,
  timeout,
  unauthorized,
  forbidden,
  conflict,
  badRequest,
  server,
  config,
}

/// Typed error thrown by [ApiClient] / [AuthService]. [message] is safe to show to the user.
class ApiException implements Exception {
  ApiException(this.kind, this.message, {this.statusCode = 0});

  final ApiErrorKind kind;
  final String message;
  final int statusCode;

  factory ApiException.network() => ApiException(
      ApiErrorKind.network, 'Serverə qoşulmaq mümkün olmadı!');
  factory ApiException.timeout() =>
      ApiException(ApiErrorKind.timeout, 'Server cavab vermir!');
  factory ApiException.config() => ApiException(
      ApiErrorKind.config, 'Server ünvanı daxil edilməyib!');

  /// Maps a non-2xx response. Understands ProblemDetails JSON and plain-text bodies.
  factory ApiException.fromResponse(int status, String body) {
    final detail = _detail(body);
    switch (status) {
      case 401:
        return ApiException(ApiErrorKind.unauthorized,
            detail ?? 'Sessiya başa çatıb!',
            statusCode: status);
      case 403:
        return ApiException(ApiErrorKind.forbidden,
            'Bu əməliyyat üçün səlahiyyətiniz yoxdur!',
            statusCode: status);
      case 409:
        return ApiException(ApiErrorKind.conflict, detail ?? 'Xəta baş verdi!',
            statusCode: status);
      case 400:
      case 422:
        return ApiException(ApiErrorKind.badRequest, detail ?? 'Xəta baş verdi!',
            statusCode: status);
      default:
        return ApiException(ApiErrorKind.server, 'Xəta baş verdi!',
            statusCode: status);
    }
  }

  static String? _detail(String body) {
    if (body.isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        // ValidationProblemDetails: prefer the first field error message.
        final errors = decoded['errors'];
        if (errors is Map) {
          for (final v in errors.values) {
            if (v is List && v.isNotEmpty && v.first is String) {
              return v.first as String;
            }
          }
        }
        final d = decoded['detail'] ?? decoded['title'];
        if (d is String && d.isNotEmpty) return d;
        return null;
      }
      if (decoded is String && decoded.isNotEmpty) return decoded;
      return null;
    } catch (_) {
      return body.length <= 200 ? body : null;
    }
  }

  @override
  String toString() => 'ApiException($kind, $statusCode, $message)';
}
