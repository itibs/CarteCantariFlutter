import 'dart:convert';

import 'package:ccc_flutter/auth_config.dart';
import 'package:ccc_flutter/models/user_data.dart';
import 'package:http/http.dart' as http;

/// Thrown when the device session is missing, revoked, or past its one-year life.
class SessionExpiredException implements Exception {
  const SessionExpiredException();
}

class UserSession {
  final String token;
  final int expiresAt;

  const UserSession({required this.token, required this.expiresAt});
}

/// Client for the user data sync API
/// (API Gateway HTTP API + Lambda + DynamoDB in the carte-cantari-backend repo).
///
/// Creating a session sends a Google ID token. Later reads and writes send the
/// opaque session token, so the app does not ask Google again on each open.
class UserDataRepository {
  final String _apiUrl;
  final String _sessionsUrl;

  UserDataRepository({String? apiUrl, String? sessionsUrl})
      : _apiUrl = apiUrl ?? USER_DATA_API_URL,
        _sessionsUrl = sessionsUrl ?? SESSIONS_API_URL;

  /// Exchanges a Google ID token for a new device session. Other devices keep
  /// their own sessions.
  Future<UserSession> createSession(String googleIdToken) async {
    final response = await http.post(
      Uri.parse(_sessionsUrl),
      headers: {
        'Authorization': 'Bearer $googleIdToken',
        'Content-Type': 'application/json',
      },
      body: '{}',
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to create session (${response.statusCode})');
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return UserSession(
      token: json['session_token'] as String,
      expiresAt: (json['expires_at'] as num).toInt(),
    );
  }

  /// Revokes this device's session. Missing or already-expired sessions are fine.
  Future<void> deleteSession(String sessionToken) async {
    final response = await http.delete(
      Uri.parse(_sessionsUrl),
      headers: {'Authorization': 'Bearer $sessionToken'},
    );
    if (response.statusCode == 401) {
      return;
    }
    if (response.statusCode != 200) {
      throw Exception('Failed to delete session (${response.statusCode})');
    }
  }

  /// Returns the stored user data, or null if the account has none yet
  /// (i.e. this is the account's first login).
  Future<UserData?> fetchUserData(String sessionToken) async {
    final response = await http.get(
      Uri.parse(_apiUrl),
      headers: {'Authorization': 'Bearer $sessionToken'},
    );
    if (response.statusCode == 200) {
      return UserData.fromJson(json.decode(response.body));
    }
    if (response.statusCode == 404) {
      return null;
    }
    if (response.statusCode == 401) {
      throw const SessionExpiredException();
    }
    throw Exception('Failed to fetch user data (${response.statusCode})');
  }

  Future<void> storeUserData(String sessionToken, UserData data) async {
    final response = await http.put(
      Uri.parse(_apiUrl),
      headers: {
        'Authorization': 'Bearer $sessionToken',
        'Content-Type': 'application/json',
      },
      body: json.encode(data.toJson()),
    );
    if (response.statusCode == 401) {
      throw const SessionExpiredException();
    }
    if (response.statusCode != 200) {
      throw Exception('Failed to store user data (${response.statusCode})');
    }
  }
}
