import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'api_client.dart';
import 'auth_service.dart';
import 'server_config.dart';
import 'session_store.dart';

/// App-wide singletons (created once in `main`).
class Services {
  Services._();

  static final navigatorKey = GlobalKey<NavigatorState>();
  static late AuthService auth;
  static late ApiClient api;

  /// Replaces the singletons (tests).
  static void configure({required AuthService authService, required ApiClient apiClient}) {
    auth = authService;
    api = apiClient;
  }

  static void init() {
    final client = http.Client();
    auth = AuthService(
      client: client,
      store: SecureSessionStore(),
      serverUrl: ServerConfig.require,
    );
    api = ApiClient(client: client, auth: auth, serverUrl: ServerConfig.require);
    auth.onSessionExpired.listen((_) {
      navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (_) => false);
    });
  }
}
