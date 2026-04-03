import 'dart:convert';

/// Модель пользователя
class User {
  final int id;
  final String username;
  final String fullName;
  final String employeeId;
  final String department;
  final String region;
  final String? phone;
  final String? email;
  final String? avatarPath;
  final bool isActive;
  final bool isAdmin;
  final DateTime? lastLoginAt;
  final DateTime createdAt;

  User({
    required this.id,
    required this.username,
    required this.fullName,
    required this.employeeId,
    required this.department,
    required this.region,
    this.phone,
    this.email,
    this.avatarPath,
    required this.isActive,
    required this.isAdmin,
    this.lastLoginAt,
    required this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      username: json['username'],
      fullName: json['full_name'],
      employeeId: json['employee_id'],
      department: json['department'],
      region: json['region'],
      phone: json['phone'],
      email: json['email'],
      avatarPath: json['avatar_path'],
      isActive: json['is_active'] ?? true,
      isAdmin: json['is_admin'] ?? false,
      lastLoginAt: json['last_login_at'] != null
          ? DateTime.parse(json['last_login_at'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'full_name': fullName,
      'employee_id': employeeId,
      'department': department,
      'region': region,
      'phone': phone,
      'email': email,
      'avatar_path': avatarPath,
      'is_active': isActive,
      'is_admin': isAdmin,
      'last_login_at': lastLoginAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}
