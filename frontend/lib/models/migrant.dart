/// Модель мигранта
class Migrant {
  final int id;
  final String fullName;
  final String nationality;
  final String passportNumber;
  final String? passportCountry;
  final DateTime? birthDate;
  final String? gender;
  final String? visaType;
  final String? visaNumber;
  final DateTime? visaIssueDate;
  final DateTime visaExpiryDate;
  final DateTime departureDeadline;
  final String status;
  final String? statusReason;
  final String? address;
  final String? city;
  final String? region;
  final double? latitude;
  final double? longitude;
  final String? phone;
  final String? email;
  final String? photoPath;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  Migrant({
    required this.id,
    required this.fullName,
    required this.nationality,
    required this.passportNumber,
    this.passportCountry,
    this.birthDate,
    this.gender,
    this.visaType,
    this.visaNumber,
    this.visaIssueDate,
    required this.visaExpiryDate,
    required this.departureDeadline,
    required this.status,
    this.statusReason,
    this.address,
    this.city,
    this.region,
    this.latitude,
    this.longitude,
    this.phone,
    this.email,
    this.photoPath,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Migrant.fromJson(Map<String, dynamic> json) {
    return Migrant(
      id: json['id'],
      fullName: json['full_name'],
      nationality: json['nationality'],
      passportNumber: json['passport_number'],
      passportCountry: json['passport_country'],
      birthDate: json['birth_date'] != null ? DateTime.parse(json['birth_date']) : null,
      gender: json['gender'],
      visaType: json['visa_type'],
      visaNumber: json['visa_number'],
      visaIssueDate: json['visa_issue_date'] != null ? DateTime.parse(json['visa_issue_date']) : null,
      visaExpiryDate: DateTime.parse(json['visa_expiry_date']),
      departureDeadline: DateTime.parse(json['departure_deadline']),
      status: json['status'],
      statusReason: json['status_reason'],
      address: json['address'],
      city: json['city'],
      region: json['region'],
      latitude: json['latitude'] != null ? double.parse(json['latitude'].toString()) : null,
      longitude: json['longitude'] != null ? double.parse(json['longitude'].toString()) : null,
      phone: json['phone'],
      email: json['email'],
      photoPath: json['photo_path'],
      notes: json['notes'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'nationality': nationality,
      'passport_number': passportNumber,
      'passport_country': passportCountry,
      'birth_date': birthDate?.toIso8601String(),
      'gender': gender,
      'visa_type': visaType,
      'visa_number': visaNumber,
      'visa_issue_date': visaIssueDate?.toIso8601String(),
      'visa_expiry_date': visaExpiryDate.toIso8601String(),
      'departure_deadline': departureDeadline.toIso8601String(),
      'status': status,
      'status_reason': statusReason,
      'address': address,
      'city': city,
      'region': region,
      'latitude': latitude,
      'longitude': longitude,
      'phone': phone,
      'email': email,
      'photo_path': photoPath,
      'notes': notes,
    };
  }

  /// Краткое представление
  MigrantShort toShort() {
    return MigrantShort(
      id: id,
      fullName: fullName,
      nationality: nationality,
      passportNumber: passportNumber,
      departureDeadline: departureDeadline,
      status: status,
      address: address,
      latitude: latitude,
      longitude: longitude,
    );
  }

  /// Получить цвет статуса
  String get statusColor {
    switch (status) {
      case 'active':
        return '#4CAF50';
      case 'departed':
        return '#2196F3';
      case 'overstayed':
        return '#F44336';
      case 'detained':
        return '#FF9800';
      default:
        return '#9E9E9E';
    }
  }

  /// Дней до выезда
  int get daysUntilDeparture {
    final now = DateTime.now();
    final difference = departureDeadline.difference(now);
    return difference.inDays;
  }

  /// Просрочен ли срок
  bool get isOverdue => daysUntilDeparture < 0;
}

/// Краткая модель мигранта
class MigrantShort {
  final int id;
  final String fullName;
  final String nationality;
  final String passportNumber;
  final DateTime departureDeadline;
  final String status;
  final String? address;
  final double? latitude;
  final double? longitude;

  MigrantShort({
    required this.id,
    required this.fullName,
    required this.nationality,
    required this.passportNumber,
    required this.departureDeadline,
    required this.status,
    this.address,
    this.latitude,
    this.longitude,
  });

  factory MigrantShort.fromJson(Map<String, dynamic> json) {
    return MigrantShort(
      id: json['id'],
      fullName: json['full_name'],
      nationality: json['nationality'],
      passportNumber: json['passport_number'],
      departureDeadline: DateTime.parse(json['departure_deadline']),
      status: json['status'],
      address: json['address'],
      latitude: json['latitude'] != null ? double.parse(json['latitude'].toString()) : null,
      longitude: json['longitude'] != null ? double.parse(json['longitude'].toString()) : null,
    );
  }
}
