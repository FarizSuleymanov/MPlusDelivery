import 'dart:convert';

/// Authenticated user session (access + refresh token, user info).
class Session {
  Session({
    required this.accessToken,
    required this.accessExpires,
    required this.refreshToken,
    required this.refreshExpires,
    required this.userGuid,
    required this.userName,
    required this.fullName,
    required this.role,
  });

  final String accessToken;
  final DateTime accessExpires; // UTC
  final String refreshToken;
  final DateTime refreshExpires; // UTC
  final String userGuid;
  final String userName;
  final String fullName;
  final int role;

  bool accessValid(DateTime now, {Duration skew = const Duration(seconds: 30)}) =>
      accessExpires.isAfter(now.add(skew));

  bool refreshValid(DateTime now) => refreshExpires.isAfter(now);

  /// Builds a session from the dapi `api/v1/Auth/mobile/*` response.
  factory Session.fromAuthResponse(Map<String, dynamic> json, DateTime now) {
    final user = json['user'] as Map<String, dynamic>;
    return Session(
      accessToken: json['accessToken'] as String,
      accessExpires: now.add(Duration(seconds: (json['expiresIn'] as num).toInt())),
      refreshToken: json['refreshToken'] as String,
      refreshExpires: DateTime.parse(json['refreshExpiresUtc'] as String).toUtc(),
      userGuid: user['guid'] as String,
      userName: user['userName'] as String,
      fullName: user['fullName'] as String,
      role: (user['role'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'accessToken': accessToken,
        'accessExpires': accessExpires.toUtc().toIso8601String(),
        'refreshToken': refreshToken,
        'refreshExpires': refreshExpires.toUtc().toIso8601String(),
        'userGuid': userGuid,
        'userName': userName,
        'fullName': fullName,
        'role': role,
      };

  factory Session.fromJson(Map<String, dynamic> json) => Session(
        accessToken: json['accessToken'] as String,
        accessExpires: DateTime.parse(json['accessExpires'] as String).toUtc(),
        refreshToken: json['refreshToken'] as String,
        refreshExpires: DateTime.parse(json['refreshExpires'] as String).toUtc(),
        userGuid: json['userGuid'] as String,
        userName: json['userName'] as String,
        fullName: json['fullName'] as String,
        role: (json['role'] as num).toInt(),
      );

  String encode() => jsonEncode(toJson());

  static Session? tryDecode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return Session.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
