/// Модель уведомления
class Notification {
  final int id;
  final int userId;
  final int? migrantId;
  final String title;
  final String message;
  final String priority;
  final String type;
  final bool isRead;
  final DateTime? readAt;
  final String? actionUrl;
  final bool pushSent;
  final DateTime createdAt;

  Notification({
    required this.id,
    required this.userId,
    this.migrantId,
    required this.title,
    required this.message,
    required this.priority,
    required this.type,
    required this.isRead,
    this.readAt,
    this.actionUrl,
    required this.pushSent,
    required this.createdAt,
  });

  factory Notification.fromJson(Map<String, dynamic> json) {
    return Notification(
      id: json['id'],
      userId: json['user_id'],
      migrantId: json['migrant_id'],
      title: json['title'],
      message: json['message'],
      priority: json['priority'],
      type: json['type'],
      isRead: json['is_read'] ?? false,
      readAt: json['read_at'] != null ? DateTime.parse(json['read_at']) : null,
      actionUrl: json['action_url'],
      pushSent: json['push_sent'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'migrant_id': migrantId,
      'title': title,
      'message': message,
      'priority': priority,
      'type': type,
      'is_read': isRead,
      'read_at': readAt?.toIso8601String(),
      'action_url': actionUrl,
      'push_sent': pushSent,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Получить цвет приоритета
  String get priorityColor {
    switch (priority) {
      case 'high':
        return '#D32F2F';
      case 'medium':
        return '#FFA000';
      case 'low':
        return '#388E3C';
      default:
        return '#757575';
    }
  }

  /// Получить иконку типа
  String get typeIcon {
    switch (type) {
      case 'departure_reminder':
        return 'flight_takeoff';
      case 'visa_expiry':
        return 'event_busy';
      case 'report_required':
        return 'assignment';
      case 'assignment':
        return 'person_add';
      case 'system':
        return 'settings';
      default:
        return 'notifications';
    }
  }
}

/// Краткая модель уведомления
class NotificationShort {
  final int id;
  final String title;
  final String message;
  final String priority;
  final bool isRead;
  final DateTime createdAt;

  NotificationShort({
    required this.id,
    required this.title,
    required this.message,
    required this.priority,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationShort.fromJson(Map<String, dynamic> json) {
    return NotificationShort(
      id: json['id'],
      title: json['title'],
      message: json['message'],
      priority: json['priority'],
      isRead: json['is_read'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
