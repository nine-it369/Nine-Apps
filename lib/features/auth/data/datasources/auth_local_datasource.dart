import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/network/api_client.dart';
import '../models/user_model.dart';

abstract class IAuthLocalDataSource {
  /// Returns the active token (memory first, then secure storage) and attaches
  /// it to the API client.
  Future<String?> getToken();

  /// Activates [token] for API calls. When [persist] is true ("Ingat perangkat
  /// ini") it is also written to secure storage; otherwise any stored session
  /// is removed so it ends when the app closes.
  Future<void> saveToken(String token, {required bool persist});

  Future<UserModel?> getCachedUser();
  Future<void> saveCachedUser(UserModel user);
  Future<void> clearSession();
}

class AuthLocalDataSourceImpl implements IAuthLocalDataSource {
  static const String _tokenKey = 'nine_auth_token';
  static const String _userKey = 'nine_auth_user';

  final ApiClient apiClient;
  final FlutterSecureStorage storage;

  String? _token;
  UserModel? _cachedUser;
  bool _persist = false;

  AuthLocalDataSourceImpl(
    this.apiClient, {
    this.storage = const FlutterSecureStorage(),
  });

  @override
  Future<String?> getToken() async {
    if (_token == null) {
      _token = await storage.read(key: _tokenKey);
      _persist = _token != null;
    }
    if (_token != null) apiClient.authInterceptor.setToken(_token);
    return _token;
  }

  @override
  Future<void> saveToken(String token, {required bool persist}) async {
    _token = token;
    _persist = persist;
    apiClient.authInterceptor.setToken(token);
    if (persist) {
      await storage.write(key: _tokenKey, value: token);
    } else {
      await _clearStorage();
    }
  }

  @override
  Future<UserModel?> getCachedUser() async {
    if (_cachedUser != null) return _cachedUser;
    final raw = await storage.read(key: _userKey);
    if (raw == null) return null;
    try {
      _cachedUser = UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException {
      await storage.delete(key: _userKey);
    }
    return _cachedUser;
  }

  @override
  Future<void> saveCachedUser(UserModel user) async {
    _cachedUser = user;
    if (_persist) {
      await storage.write(key: _userKey, value: jsonEncode(user.toJson()));
    }
  }

  @override
  Future<void> clearSession() async {
    _token = null;
    _cachedUser = null;
    _persist = false;
    apiClient.authInterceptor.setToken(null);
    await _clearStorage();
  }

  Future<void> _clearStorage() async {
    await storage.delete(key: _tokenKey);
    await storage.delete(key: _userKey);
  }
}
