import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Login fields kept for "remember me", in the platform's secure storage.
class CredentialStore {
  const CredentialStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'mplus_login';
  final FlutterSecureStorage _storage;

  /// Null when nothing is saved or the value cannot be read.
  Future<({String userName, String password})?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return null;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return (
        userName: json['userName'] as String,
        password: json['password'] as String,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String userName, String password) => _storage.write(
      key: _key,
      value: jsonEncode({'userName': userName, 'password': password}));

  Future<void> clear() => _storage.delete(key: _key);
}
