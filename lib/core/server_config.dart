import 'package:shared_preferences/shared_preferences.dart';
import 'api_exception.dart';

/// Server base URL chosen on the settings page (e.g. `http://host:6543`), without trailing slash.
class ServerConfig {
  static const _key = 'server';

  static String normalize(String url) {
    var u = url.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }

  static Future<String> read() async {
    final prefs = await SharedPreferences.getInstance();
    return normalize(prefs.getString(_key) ?? '');
  }

  static Future<String> require() async {
    final url = await read();
    if (url.isEmpty) throw ApiException.config();
    return url;
  }

  static Future<void> save(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, normalize(url));
  }
}
