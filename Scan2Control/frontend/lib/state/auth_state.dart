import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/auth/data/auth_repository.dart';

class AuthUser {
  final int id;
  final String email;
  final String name;
  final String surname;
  final String role;

  const AuthUser({
    required this.id,
    required this.email,
    this.name = '',
    this.surname = '',
    required this.role,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'],
      email: json['email'],
      name: json['name'] ?? '',
      surname: json['surname'] ?? '',
      role: json['role'] ?? 'operator',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'surname': surname,
    'role': role,
  };

  String get fullName {
    final parts = [name, surname].where((s) => s.isNotEmpty);
    return parts.isNotEmpty ? parts.join(' ') : email;
  }

  bool get isAdmin => role == 'admin';
  bool get isOperator => role == 'operator';
  bool get isManager => role == 'manager';
  bool get isMaintenance => role == 'maintenance';

  /// Môže ovládať linku (skenovanie, PLC príkazy)
  bool get canControlLine => role == 'operator' || role == 'admin' || role == 'maintenance';

  /// Môže spravovať účty
  bool get canManageUsers => role == 'admin' || role == 'manager';

  /// Môže vidieť históriu prihlásení
  bool get canViewHistory => role == 'manager' || role == 'admin';

  /// Môže vidieť zoznam zariadení
  bool get canViewDevices => role == 'admin' || role == 'manager' || role == 'maintenance';

  /// Môže spravovať zariadenia (pridávať/upravovať/mazať)
  bool get canManageDevices => role == 'admin' || role == 'maintenance';

  /// Môže nahrávať materiály do AI KB
  bool get canManageKB => role == 'admin' || role == 'manager' || role == 'maintenance';

  /// Môže vidieť logy príkazov (všetci okrem operátora)
  bool get canViewLogs => role == 'admin' || role == 'manager' || role == 'maintenance';

  /// Nemôže byť odpojený z linky iným používateľom
  bool get isUndisplaceable => role == 'maintenance';

  /// Má prístup k AI asistentovi
  bool get canUseAI => true; // všetky role
}

class AuthState {
  final bool isAuthenticated;
  final String? token;
  final AuthUser? user;
  final bool isLoading;
  final bool mustChangePassword;
  final bool isRestoring;

  const AuthState({
    this.isAuthenticated = false,
    this.token,
    this.user,
    this.isLoading = false,
    this.mustChangePassword = false,
    this.isRestoring = true,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    String? token,
    AuthUser? user,
    bool? isLoading,
    bool? mustChangePassword,
    bool? isRestoring,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      token: token ?? this.token,
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      isRestoring: isRestoring ?? this.isRestoring,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;

  AuthNotifier(this._repo) : super(const AuthState());

  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  Future<String?> login(String email, String password) async {
    state = state.copyWith(isLoading: true);
    try {
      debugPrint('[AUTH] login request to backend...');
      final result = await _repo.login(email, password);
      debugPrint('[AUTH] login response: $result');
      if (result == null) {
        state = state.copyWith(isLoading: false);
        return 'invalidCredentials';
      }

      final token = result['access_token'] as String;
      final mustChange = result['must_change_password'] == true;
      debugPrint('[AUTH] got token, must_change_password=$mustChange, fetching user profile...');

      final user = await _repo.getMe(token);
      debugPrint('[AUTH] getMe response: $user');
      if (user == null) {
        state = state.copyWith(isLoading: false);
        return 'serverError';
      }

      final authUser = AuthUser.fromJson(user);
      await _saveToPrefs(token, authUser);

      state = AuthState(
        isAuthenticated: true,
        token: token,
        user: authUser,
        isLoading: false,
        mustChangePassword: mustChange,
      );
      if (mustChange) return 'mustChangePassword';
      return null;
    } on AccountNotApprovedException {
      state = state.copyWith(isLoading: false);
      return 'accountPendingApproval';
    } catch (e) {
      state = state.copyWith(isLoading: false);
      return 'connectionError';
    }
  }

  void updateUser(AuthUser user) {
    state = state.copyWith(user: user);
    _saveToPrefs(state.token!, user);
  }

  Future<bool> changePassword(String newPassword) async {
    final token = state.token;
    if (token == null) return false;
    final ok = await _repo.changePassword(token, newPassword);
    if (ok) {
      state = state.copyWith(mustChangePassword: false);
    }
    return ok;
  }

  Future<void> logout() async {
    final token = state.token;
    if (token != null) await _repo.serverLogout(token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    state = const AuthState(isRestoring: false);
  }

  Future<bool> tryRestoreSession() async {
    state = state.copyWith(isLoading: true, isRestoring: true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_tokenKey);
      final userJson = prefs.getString(_userKey);

      debugPrint('[AUTH] tryRestore: token=${token != null ? "exists(${token.length}chars)" : "null"}, userJson=${userJson != null ? "exists" : "null"}');

      if (token == null || userJson == null) {
        debugPrint('[AUTH] tryRestore: no saved session');
        state = const AuthState(isRestoring: false);
        return false;
      }

      try {
        final user = await _repo.getMe(token);
        if (user == null) {
          debugPrint('[AUTH] tryRestore: getMe returned null (token invalid/expired), logging out');
          await logout();
          state = const AuthState(isRestoring: false);
          return false;
        }
        final authUser = AuthUser.fromJson(user);
        await _saveToPrefs(token, authUser);

        debugPrint('[AUTH] tryRestore: session restored for ${authUser.email}');
        state = AuthState(
          isAuthenticated: true,
          token: token,
          user: authUser,
          isRestoring: false,
        );
        return true;
      } catch (e) {
        debugPrint('[AUTH] tryRestore: network error ($e), using cached data');
        final authUser = AuthUser.fromJson(json.decode(userJson));
        state = AuthState(
          isAuthenticated: true,
          token: token,
          user: authUser,
          isRestoring: false,
        );
        return true;
      }
    } catch (e) {
      debugPrint('[AUTH] tryRestore: unexpected error: $e');
      state = const AuthState(isRestoring: false);
      return false;
    }
  }

  Future<void> _saveToPrefs(String token, AuthUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, json.encode(user.toJson()));
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(AuthRepository());
});
