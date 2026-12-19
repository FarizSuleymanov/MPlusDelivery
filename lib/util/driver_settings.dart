import '../core/services.dart';

/// Server-side parameters (`Settings/GetParameters`) the driver app depends on.
class DriverSettingsData {
  const DriverSettingsData({
    this.gpsAccuracy = 50,
    this.gpsControl = false,
    this.addImages = false,
    this.ftpServer = '',
    this.ftpUser = '',
    this.ftpPassword = '',
    this.ftpPort = 21,
  });

  /// Maximum allowed distance (meters) between driver and client to deliver.
  final int gpsAccuracy;
  final bool gpsControl;
  final bool addImages;
  final String ftpServer;
  final String ftpUser;
  final String ftpPassword;
  final int ftpPort;

  /// Parses the `[{name, value}, ...]` list. Unknown/invalid entries keep their defaults.
  factory DriverSettingsData.fromJson(dynamic json) {
    var gpsAccuracy = 50;
    var gpsControl = false;
    var addImages = false;
    var ftpServer = '', ftpUser = '', ftpPassword = '';
    var ftpPort = 21;
    if (json is List) {
      for (final e in json) {
        if (e is! Map) continue;
        final value = (e['value'] ?? '').toString();
        switch (e['name']) {
          case 'GPSAccuracy':
            gpsAccuracy = int.tryParse(value.trim()) ?? gpsAccuracy;
          case 'GPSControl':
            gpsControl = value != '0';
          case 'AddImages':
            addImages = value != '0';
          case 'FTPServer':
            ftpServer = value;
          case 'FTPUser':
            ftpUser = value;
          case 'FTPassword':
            ftpPassword = value;
          case 'FTPPort':
            ftpPort = int.tryParse(value.trim()) ?? ftpPort;
        }
      }
    }
    return DriverSettingsData(
      gpsAccuracy: gpsAccuracy,
      gpsControl: gpsControl,
      addImages: addImages,
      ftpServer: ftpServer,
      ftpUser: ftpUser,
      ftpPassword: ftpPassword,
      ftpPort: ftpPort,
    );
  }
}

/// In-memory cache of [DriverSettingsData]. Valid for one user (by [userKey]) and [ttl];
/// concurrent callers share one request. A failed request is never cached.
class DriverSettings {
  DriverSettings({
    required Future<dynamic> Function() fetch,
    required String? Function() userKey,
    DateTime Function()? now,
    this.ttl = const Duration(minutes: 15),
  })  : _fetch = fetch,
        _userKey = userKey,
        _now = now ?? DateTime.now;

  /// App-wide instance backed by the authenticated API client.
  static final DriverSettings instance = DriverSettings(
    fetch: () => Services.api.post('Settings/GetParameters', {}),
    userKey: () => Services.auth.session?.userGuid,
  );

  final Future<dynamic> Function() _fetch;
  final String? Function() _userKey;
  final DateTime Function() _now;
  final Duration ttl;

  DriverSettingsData? _data;
  String? _dataUser;
  DateTime? _loadedAt;
  Future<DriverSettingsData>? _inFlight;
  String? _inFlightUser;
  int _generation = 0; // bumped by invalidate() so late results are dropped

  /// Cached settings, or a fresh load when missing, expired, [refresh]ed or the user changed.
  /// Throws whatever the fetch throws (e.g. `ApiException`).
  Future<DriverSettingsData> get({bool refresh = false}) {
    final user = _userKey();
    final data = _data;
    final loadedAt = _loadedAt;
    if (!refresh &&
        data != null &&
        _dataUser == user &&
        loadedAt != null &&
        _now().difference(loadedAt) < ttl) {
      return Future.value(data);
    }
    final running = _inFlight;
    if (!refresh && running != null && _inFlightUser == user) return running;

    late final Future<DriverSettingsData> f;
    f = _load(user, _generation).whenComplete(() {
      if (identical(_inFlight, f)) {
        _inFlight = null;
        _inFlightUser = null;
      }
    });
    _inFlight = f;
    _inFlightUser = user;
    return f;
  }

  Future<DriverSettingsData> _load(String? user, int generation) async {
    final parsed = DriverSettingsData.fromJson(await _fetch());
    // Do not store the result if the user changed or the cache was invalidated meanwhile.
    if (_generation == generation && _userKey() == user) {
      _data = parsed;
      _dataUser = user;
      _loadedAt = _now();
    }
    return parsed;
  }

  /// Forget the cached value (next [get] reloads).
  void invalidate() {
    _generation++;
    _data = null;
    _dataUser = null;
    _loadedAt = null;
    _inFlight = null;
    _inFlightUser = null;
  }
}
