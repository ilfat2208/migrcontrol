/// Модель отчёта
class Report {
  final int id;
  final int migrantId;
  final int userId;
  final String migrantStatus;
  final DateTime visitDate;
  final String? addressVisited;
  final double? latitude;
  final double? longitude;
  final String? comment;
  final List<String>? photos;
  final List<String>? documents;
  final String? witnessInfo;
  final bool followUpRequired;
  final DateTime? followUpDate;
  final bool isVerified;
  final int? verifiedBy;
  final DateTime? verifiedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Report({
    required this.id,
    required this.migrantId,
    required this.userId,
    required this.migrantStatus,
    required this.visitDate,
    this.addressVisited,
    this.latitude,
    this.longitude,
    this.comment,
    this.photos,
    this.documents,
    this.witnessInfo,
    required this.followUpRequired,
    this.followUpDate,
    required this.isVerified,
    this.verifiedBy,
    this.verifiedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Report.fromJson(Map<String, dynamic> json) {
    return Report(
      id: json['id'],
      migrantId: json['migrant_id'],
      userId: json['user_id'],
      migrantStatus: json['migrant_status'],
      visitDate: DateTime.parse(json['visit_date']),
      addressVisited: json['address_visited'],
      latitude: json['coordinates_lat'] != null 
          ? double.parse(json['coordinates_lat'].toString()) 
          : null,
      longitude: json['coordinates_lng'] != null 
          ? double.parse(json['coordinates_lng'].toString()) 
          : null,
      comment: json['comment'],
      photos: json['photos'] != null 
          ? List<String>.from(json['photos']) 
          : null,
      documents: json['documents'] != null 
          ? List<String>.from(json['documents']) 
          : null,
      witnessInfo: json['witness_info'],
      followUpRequired: json['follow_up_required'] ?? false,
      followUpDate: json['follow_up_date'] != null 
          ? DateTime.parse(json['follow_up_date']) 
          : null,
      isVerified: json['is_verified'] ?? false,
      verifiedBy: json['verified_by'],
      verifiedAt: json['verified_at'] != null 
          ? DateTime.parse(json['verified_at']) 
          : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'migrant_id': migrantId,
      'user_id': userId,
      'migrant_status': migrantStatus,
      'visit_date': visitDate.toIso8601String(),
      'address_visited': addressVisited,
      'coordinates_lat': latitude,
      'coordinates_lng': longitude,
      'comment': comment,
      'photos': photos,
      'documents': documents,
      'witness_info': witnessInfo,
      'follow_up_required': followUpRequired,
      'follow_up_date': followUpDate?.toIso8601String(),
      'is_verified': isVerified,
      'verified_by': verifiedBy,
      'verified_at': verifiedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Статус отчёта (цвет)
  String get statusColor {
    switch (migrantStatus) {
      case 'found':
        return '#4CAF50';
      case 'not_found':
        return '#FF9800';
      case 'departed':
        return '#2196F3';
      case 'detained':
        return '#F44336';
      case 'address_changed':
        return '#9C27B0';
      default:
        return '#757575';
    }
  }

  /// Статус отчёта (текст)
  String get statusText {
    switch (migrantStatus) {
      case 'found':
        return 'Найден';
      case 'not_found':
        return 'Не найден';
      case 'departed':
        return 'Покинул страну';
      case 'detained':
        return 'Задержан';
      case 'address_changed':
        return 'Адрес изменён';
      default:
        return 'Другое';
    }
  }
}

/// Модель для создания отчёта
class ReportCreate {
  final int migrantId;
  final String migrantStatus;
  final DateTime visitDate;
  final String? addressVisited;
  final double? latitude;
  final double? longitude;
  final String? comment;
  final bool followUpRequired;
  final DateTime? followUpDate;

  ReportCreate({
    required this.migrantId,
    required this.migrantStatus,
    required this.visitDate,
    this.addressVisited,
    this.latitude,
    this.longitude,
    this.comment,
    this.followUpRequired = false,
    this.followUpDate,
  });

  Map<String, dynamic> toJson() {
    return {
      'migrant_id': migrantId,
      'migrant_status': migrantStatus,
      'visit_date': visitDate.toIso8601String(),
      'address_visited': addressVisited,
      'coordinates_lat': latitude,
      'coordinates_lng': longitude,
      'comment': comment,
      'follow_up_required': followUpRequired,
      'follow_up_date': followUpDate?.toIso8601String(),
    };
  }
}
