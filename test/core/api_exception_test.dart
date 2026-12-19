import 'package:flutter_test/flutter_test.dart';
import 'package:mplusdelivery/core/api_exception.dart';

void main() {
  test('ValidationProblemDetails: first field error wins over generic detail', () {
    final e = ApiException.fromResponse(400,
        '{"title":"Bad Request","detail":"One or more validation errors occurred.","errors":{"newPassword":["Password too weak."]}}');
    expect(e.message, 'Password too weak.');
    expect(e.kind, ApiErrorKind.badRequest);
  });

  test('plain JSON string body and plain text body', () {
    expect(ApiException.fromResponse(409, '"Locked by another driver"').message,
        'Locked by another driver');
    expect(ApiException.fromResponse(409, 'Locked').message, 'Locked');
  });

  test('empty body falls back to generic Azerbaijani text', () {
    expect(ApiException.fromResponse(400, '').message, 'Xəta yarandı!');
    expect(ApiException.fromResponse(500, 'boom').message, 'Xəta yarandı!');
  });

  test('very long non-JSON bodies are not shown', () {
    expect(ApiException.fromResponse(409, 'x' * 500).message, 'Xəta yarandı!');
  });
}
