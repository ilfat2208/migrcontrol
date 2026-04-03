import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/notification.dart';
import '../services/api_service.dart';

/// Провайдер уведомлений
class NotificationsNotifier extends StateNotifier<NotificationsState> {
  NotificationsNotifier() : super(NotificationsState.initial());

  /// Загрузка списка уведомлений
  Future<void> loadNotifications({
    int page = 1,
    int limit = 20,
    bool? isRead,
    String? priority,
    String? type,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final params = <String, String>{
        'skip': ((page - 1) * limit).toString(),
        'limit': limit.toString(),
      };

      if (isRead != null) params['is_read'] = isRead.toString();
      if (priority != null) params['priority'] = priority;
      if (type != null) params['type'] = type;

      final response = await ApiService.get('/notifications', params: params);

      final notifications = (response['items'] as List)
          .map((item) => NotificationShort.fromJson(item))
          .toList();

      state = NotificationsState(
        notifications: notifications,
        unreadCount: state.unreadCount,
        total: int.parse(response['total']?.toString() ?? '0'),
        page: int.parse(response['page']?.toString() ?? '1'),
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Загрузка количества непрочитанных
  Future<void> loadUnreadCount() async {
    try {
      final response = await ApiService.get('/notifications/unread-count');
      state = state.copyWith(unreadCount: response['unread_count'] ?? 0);
    } catch (e) {
      // Игнорируем ошибки
    }
  }

  /// Отметка как прочитанные
  Future<void> markAsRead(List<int> notificationIds) async {
    try {
      await ApiService.post('/notifications/mark-read', notificationIds);

      // Обновляем список
      state = state.copyWith(
        notifications: state.notifications
            .map((n) => notificationIds.contains(n.id)
                ? NotificationShort(
                    id: n.id,
                    title: n.title,
                    message: n.message,
                    priority: n.priority,
                    isRead: true,
                    createdAt: n.createdAt,
                  )
                : n)
            .toList(),
      );

      await loadUnreadCount();
    } catch (e) {
      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }

  /// Отметка всех как прочитанные
  Future<void> markAllAsRead() async {
    try {
      await ApiService.post('/notifications/mark-all-read', {});

      state = state.copyWith(
        notifications: state.notifications
            .map((n) => NotificationShort(
                  id: n.id,
                  title: n.title,
                  message: n.message,
                  priority: n.priority,
                  isRead: true,
                  createdAt: n.createdAt,
                ))
            .toList(),
        unreadCount: 0,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }

  /// Удаление уведомления
  Future<void> deleteNotification(int id) async {
    try {
      await ApiService.delete('/notifications/$id');

      state = state.copyWith(
        notifications: state.notifications.where((n) => n.id != id).toList(),
      );

      await loadUnreadCount();
    } catch (e) {
      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }

  /// Очистка
  void clear() {
    state = NotificationsState.initial();
  }
}

/// Состояние уведомлений
class NotificationsState {
  final List<NotificationShort> notifications;
  final int unreadCount;
  final int total;
  final int page;
  final bool isLoading;
  final String? error;

  NotificationsState({
    required this.notifications,
    required this.unreadCount,
    required this.total,
    required this.page,
    required this.isLoading,
    this.error,
  });

  factory NotificationsState.initial() {
    return NotificationsState(
      notifications: [],
      unreadCount: 0,
      total: 0,
      page: 1,
      isLoading: false,
      error: null,
    );
  }

  NotificationsState copyWith({
    List<NotificationShort>? notifications,
    int? unreadCount,
    int? total,
    int? page,
    bool? isLoading,
    String? error,
  }) {
    return NotificationsState(
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
      total: total ?? this.total,
      page: page ?? this.page,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

/// Провайдер
final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  return NotificationsNotifier();
});
