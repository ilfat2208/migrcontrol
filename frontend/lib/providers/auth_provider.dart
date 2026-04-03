import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import '../models/auth_token.dart';
import '../services/api_service.dart';

/// Провайдер авторизации
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(AuthState.initial());

  /// Вход в систему
  Future<void> login(String username, String password) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await ApiService.post('/auth/login', {
        'username': username,
        'password': password,
      });

      final token = AuthToken.fromJson(response);
      await ApiService.saveToken(token.accessToken);

      // Получение информации о пользователе
      final userResponse = await ApiService.get('/auth/me');
      final user = User.fromJson(userResponse);

      state = AuthState(
        user: user,
        token: token,
        isAuthenticated: true,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      rethrow;
    }
  }

  /// Выход из системы
  Future<void> logout() async {
    try {
      await ApiService.post('/auth/logout', {});
    } catch (_) {
      // Игнорируем ошибки при выходе
    }

    await ApiService.clearToken();
    state = AuthState.initial();
  }

  /// Загрузка информации о пользователе
  Future<void> loadUser() async {
    final token = await ApiService.getToken();
    if (token == null) {
      state = AuthState.initial();
      return;
    }

    state = state.copyWith(isLoading: true);

    try {
      final response = await ApiService.get('/auth/me');
      final user = User.fromJson(response);

      state = AuthState(
        user: user,
        token: AuthToken(
          accessToken: token,
          refreshToken: '',
          tokenType: 'bearer',
          expiresIn: 0,
        ),
        isAuthenticated: true,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      await ApiService.clearToken();
      state = AuthState.initial();
    }
  }

  /// Обновление токена
  Future<void> refreshToken(String refreshToken) async {
    try {
      final response = await ApiService.post('/auth/refresh', {
        'refresh_token': refreshToken,
      });

      final token = AuthToken.fromJson(response);
      await ApiService.saveToken(token.accessToken);

      state = state.copyWith(
        token: token,
      );
    } catch (e) {
      await ApiService.clearToken();
      state = AuthState.initial();
      rethrow;
    }
  }
}

/// Состояние авторизации
class AuthState {
  final User? user;
  final AuthToken? token;
  final bool isAuthenticated;
  final bool isLoading;
  final String? error;

  AuthState({
    this.user,
    this.token,
    required this.isAuthenticated,
    required this.isLoading,
    this.error,
  });

  factory AuthState.initial() {
    return AuthState(
      isAuthenticated: false,
      isLoading: false,
      error: null,
    );
  }

  AuthState copyWith({
    User? user,
    AuthToken? token,
    bool? isAuthenticated,
    bool? isLoading,
    String? error,
  }) {
    return AuthState(
      user: user ?? this.user,
      token: token ?? this.token,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

/// Провайдер
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
