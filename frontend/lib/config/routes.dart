import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../screens/login/login_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/map/map_screen.dart';
import '../screens/reports/reports_screen.dart';
import '../screens/translator/translator_screen.dart';
import '../screens/migrant_detail/migrant_detail_screen.dart';
import '../screens/report_create/report_create_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/profile/profile_screen.dart';

/// Провайдер для роутера
final routerProvider = Provider<GoRouter>((ref) => router);

/// Конфигурация маршрутов приложения
final GoRouter router = GoRouter(
  initialLocation: '/login',
  routes: [
    // Экран входа
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (context, state) => const LoginScreen(),
    ),
    
    // Главный экран с навигацией
    GoRoute(
      path: '/',
      name: 'home',
      builder: (context, state) => const HomeScreen(),
    ),
    
    // Карта
    GoRoute(
      path: '/map',
      name: 'map',
      builder: (context, state) => const MapScreen(),
    ),
    
    // Отчёты
    GoRoute(
      path: '/reports',
      name: 'reports',
      builder: (context, state) => const ReportsScreen(),
    ),
    
    // Переводчик
    GoRoute(
      path: '/translator',
      name: 'translator',
      builder: (context, state) => const TranslatorScreen(),
    ),
    
    // Детали мигранта
    GoRoute(
      path: '/migrant/:id',
      name: 'migrant-detail',
      builder: (context, state) {
        final migrantId = state.pathParameters['id']!;
        return MigrantDetailScreen(migrantId: migrantId);
      },
    ),
    
    // Создание отчёта
    GoRoute(
      path: '/report/create',
      name: 'report-create',
      builder: (context, state) {
        final migrantId = state.uri.queryParameters['migrant_id'];
        return ReportCreateScreen(migrantId: migrantId);
      },
    ),
    
    // Уведомления
    GoRoute(
      path: '/notifications',
      name: 'notifications',
      builder: (context, state) => const NotificationsScreen(),
    ),
    
    // Профиль
    GoRoute(
      path: '/profile',
      name: 'profile',
      builder: (context, state) => const ProfileScreen(),
    ),
  ],
  
  // Обработка ошибок маршрутизации
  errorBuilder: (context, state) => Scaffold(
    body: Center(
      child: Text('Страница не найдена: ${state.uri.path}'),
    ),
  ),
);
