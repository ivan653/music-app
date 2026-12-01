import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:music_player/api_config.dart';
import 'package:music_player/data_types/user.dart';
import 'package:music_player/tokens_manager.dart';

class AuthResult {
  final bool success;
  final String message;
  final User? user;

  const AuthResult({
    required this.success,
    required this.message,
    this.user,
  });
}

class AuthController extends ChangeNotifier {
  String? _token;
  User? _currentUser;
  bool _isInitializing = true;
  bool _isSubmitting = false;

  bool get isLoggedIn => _token != null && _currentUser != null;
  bool get isInitializing => _isInitializing;
  bool get isSubmitting => _isSubmitting;
  User? get currentUser => _currentUser;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  String? get token => _token;

  AuthController() {
    restoreSession();
  }

  Map<String, String> _authHeaders(String token) => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

  Future<void> restoreSession() async {
    _isInitializing = true;
    notifyListeners();

    try {
      final savedToken = await getToken();
      if (savedToken == null || savedToken.isEmpty) {
        _token = null;
        _currentUser = null;
        return;
      }

      final response = await http.get(
        ApiConfig.uri('/auth/me'),
        headers: _authHeaders(savedToken),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        _token = savedToken;
        _currentUser = User.fromJson(data['user'] as Map<String, dynamic>);
      } else {
        await deleteToken();
        _token = null;
        _currentUser = null;
      }
    } catch (_) {
      _token = null;
      _currentUser = null;
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<AuthResult> login(String username, String password) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final response = await http.post(
        ApiConfig.uri('/auth/login'),
        body: jsonEncode({'username': username.trim(), 'password': password}),
        headers: {'Content-Type': 'application/json'},
      );

      final data = _tryDecode(response.body);

      if (response.statusCode == 200 && data['token'] != null) {
        _token = data['token'] as String;
        _currentUser = User.fromJson(data['user'] as Map<String, dynamic>);
        await saveToken(_token!);
        return AuthResult(
          success: true,
          message: 'Login successful',
          user: _currentUser,
        );
      }

      return AuthResult(
        success: false,
        message: (data['error'] ?? 'Login failed (${response.statusCode})')
            .toString(),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Connection error: $e',
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<AuthResult> register(String username, String password) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final response = await http.post(
        ApiConfig.uri('/auth/register'),
        body: jsonEncode({'username': username.trim(), 'password': password}),
        headers: {'Content-Type': 'application/json'},
      );

      final data = _tryDecode(response.body);

      if (response.statusCode == 201) {
        final userJson = data['user'] as Map<String, dynamic>?;
        final user = userJson != null ? User.fromJson(userJson) : null;
        return AuthResult(
          success: true,
          message: (data['message'] ??
                  'Registration submitted. Wait for admin approval.')
              .toString(),
          user: user,
        );
      }

      return AuthResult(
        success: false,
        message:
            (data['error'] ?? 'Registration failed (${response.statusCode})')
                .toString(),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Connection error: $e',
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<List<User>> fetchActiveUsers() async {
    final token = _token ?? await getToken();
    if (token == null) return [];

    final response = await http.get(
      ApiConfig.uri('/auth/users/active'),
      headers: _authHeaders(token),
    );
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(User.fromJson)
          .toList();
    }
    return [];
  }

  Future<List<User>> adminFetchUsers() async {
    final token = _token ?? await getToken();
    if (token == null) return [];

    final response = await http.get(
      ApiConfig.uri('/auth/users'),
      headers: _authHeaders(token),
    );
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(User.fromJson)
          .toList();
    }
    throw Exception(_extractError(response.body, 'Failed to fetch users'));
  }

  Future<User> adminCreateUser({
    required String username,
    required String password,
    String role = 'USER',
    String status = 'ACTIVE',
  }) async {
    final token = _token ?? await getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.post(
      ApiConfig.uri('/auth/users'),
      headers: _authHeaders(token),
      body: jsonEncode({
        'username': username.trim(),
        'password': password,
        'role': role,
        'status': status,
      }),
    );

    if (response.statusCode == 201) {
      return User.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception(_extractError(response.body, 'Failed to create user'));
  }

  Future<User> adminUpdateUserStatus(String userId, String status) async {
    final token = _token ?? await getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.patch(
      ApiConfig.uri('/auth/users/$userId/status'),
      headers: _authHeaders(token),
      body: jsonEncode({'status': status}),
    );

    if (response.statusCode == 200) {
      return User.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception(_extractError(response.body, 'Failed to update status'));
  }

  Future<User> adminUpdateUserRole(String userId, String role) async {
    final token = _token ?? await getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.patch(
      ApiConfig.uri('/auth/users/$userId/role'),
      headers: _authHeaders(token),
      body: jsonEncode({'role': role}),
    );

    if (response.statusCode == 200) {
      return User.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw Exception(_extractError(response.body, 'Failed to update role'));
  }

  Future<void> adminDeleteUser(String userId) async {
    final token = _token ?? await getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.delete(
      ApiConfig.uri('/auth/users/$userId'),
      headers: _authHeaders(token),
    );

    if (response.statusCode != 204) {
      throw Exception(_extractError(response.body, 'Failed to delete user'));
    }
  }

  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    await deleteToken();
    notifyListeners();
  }

  Map<String, dynamic> _tryDecode(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  String _extractError(String body, String fallback) {
    final map = _tryDecode(body);
    return (map['error'] ?? fallback).toString();
  }
}
