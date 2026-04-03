import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../models/report.dart';
import '../services/api_service.dart';

/// Провайдер отчётов
class ReportsNotifier extends StateNotifier<ReportsState> {
  ReportsNotifier() : super(ReportsState.initial());

  final ImagePicker _picker = ImagePicker();

  /// Загрузка списка отчётов
  Future<void> loadReports({
    int page = 1,
    int limit = 20,
    int? migrantId,
    String? status,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final params = <String, String>{
        'skip': ((page - 1) * limit).toString(),
        'limit': limit.toString(),
      };

      if (migrantId != null) params['migrant_id'] = migrantId.toString();
      if (status != null) params['status'] = status;

      final response = await ApiService.get('/reports', params: params);

      final reports = (response['items'] as List)
          .map((item) => Report.fromJson(item))
          .toList();

      state = ReportsState(
        reports: reports,
        selectedPhotos: [],
        total: int.parse(response['total']?.toString() ?? '0'),
        page: int.parse(response['page']?.toString() ?? '1'),
        isLoading: false,
        isSubmitting: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Загрузка конкретного отчёта
  Future<void> loadReport(int reportId) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await ApiService.get('/reports/$reportId');
      final report = Report.fromJson(response);

      state = state.copyWith(
        selectedReport: report,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Создание отчёта с фото
  Future<void> createReport({
    required int migrantId,
    required String migrantStatus,
    required DateTime visitDate,
    String? addressVisited,
    double? latitude,
    double? longitude,
    String? comment,
    bool followUpRequired = false,
    DateTime? followUpDate,
  }) async {
    state = state.copyWith(isSubmitting: true, error: null);

    try {
      // Формируем multipart запрос
      final fields = <String, String>{
        'migrant_id': migrantId.toString(),
        'migrant_status': migrantStatus,
        'visit_date': visitDate.toIso8601String(),
        if (addressVisited != null) 'address_visited': addressVisited,
        if (latitude != null) 'latitude': latitude.toString(),
        if (longitude != null) 'longitude': longitude.toString(),
        if (comment != null) 'comment': comment,
        'follow_up_required': followUpRequired.toString(),
        if (followUpDate != null) 'follow_up_date': followUpDate.toIso8601String().split('T')[0],
      };

      // Добавляем фото
      final photos = state.selectedPhotos;
      final files = <String, List<String>>{};
      
      for (int i = 0; i < photos.length; i++) {
        files['photos'] ??= [];
        files['photos']!.add(photos[i].path);
      }

      final response = await ApiService.uploadMultipart(
        '/reports',
        fields: fields,
        files: files,
      );

      final report = Report.fromJson(response);

      state = state.copyWith(
        isSubmitting: false,
        selectedReport: report,
        selectedPhotos: [],
      );

      // Обновляем список
      await loadReports();
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        error: e.toString(),
      );
      rethrow;
    }
  }

  /// Выбор фото с камеры
  Future<void> pickPhotoFromCamera() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (photo != null) {
        state = state.copyWith(
          selectedPhotos: [...state.selectedPhotos, SelectedPhoto(path: photo.path)],
        );
      }
    } catch (e) {
      state = state.copyWith(error: 'Ошибка при съёмке фото: $e');
    }
  }

  /// Выбор фото из галереи
  Future<void> pickPhotoFromGallery() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (images.isNotEmpty) {
        state = state.copyWith(
          selectedPhotos: [
            ...state.selectedPhotos,
            ...images.map((img) => SelectedPhoto(path: img.path)),
          ],
        );
      }
    } catch (e) {
      state = state.copyWith(error: 'Ошибка при выборе фото: $e');
    }
  }

  /// Удаление выбранного фото
  void removeSelectedPhoto(int index) {
    final photos = List<SelectedPhoto>.from(state.selectedPhotos);
    photos.removeAt(index);
    state = state.copyWith(selectedPhotos: photos);
  }

  /// Очистка выбранных фото
  void clearSelectedPhotos() {
    state = state.copyWith(selectedPhotos: []);
  }

  /// Удаление отчёта
  Future<void> deleteReport(int reportId) async {
    try {
      await ApiService.delete('/reports/$reportId');
      await loadReports();
    } catch (e) {
      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }

  /// Обновление отчёта
  Future<void> updateReport(int reportId, Map<String, dynamic> data) async {
    try {
      await ApiService.put('/reports/$reportId', data);
      await loadReport(reportId);
      await loadReports();
    } catch (e) {
      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }

  /// Очистка
  void clear() {
    state = ReportsState.initial();
  }
}

/// Состояние отчётов
class ReportsState {
  final List<Report> reports;
  final Report? selectedReport;
  final List<SelectedPhoto> selectedPhotos;
  final int total;
  final int page;
  final bool isLoading;
  final bool isSubmitting;
  final String? error;

  ReportsState({
    required this.reports,
    this.selectedReport,
    required this.selectedPhotos,
    required this.total,
    required this.page,
    required this.isLoading,
    required this.isSubmitting,
    this.error,
  });

  factory ReportsState.initial() {
    return ReportsState(
      reports: [],
      selectedPhotos: [],
      total: 0,
      page: 1,
      isLoading: false,
      isSubmitting: false,
      error: null,
    );
  }

  ReportsState copyWith({
    List<Report>? reports,
    Report? selectedReport,
    List<SelectedPhoto>? selectedPhotos,
    int? total,
    int? page,
    bool? isLoading,
    bool? isSubmitting,
    String? error,
  }) {
    return ReportsState(
      reports: reports ?? this.reports,
      selectedReport: selectedReport ?? this.selectedReport,
      selectedPhotos: selectedPhotos ?? this.selectedPhotos,
      total: total ?? this.total,
      page: page ?? this.page,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: error ?? this.error,
    );
  }
}

/// Выбранное фото
class SelectedPhoto {
  final String path;
  SelectedPhoto({required this.path});
}

/// Провайдер
final reportsProvider =
    StateNotifierProvider<ReportsNotifier, ReportsState>((ref) {
  return ReportsNotifier();
});
