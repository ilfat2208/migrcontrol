import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/migrant.dart';
import '../services/api_service.dart';

/// Провайдер списка мигрантов
class MigrantsNotifier extends StateNotifier<MigrantsState> {
  MigrantsNotifier() : super(MigrantsState.initial());

  /// Загрузка списка мигрантов
  Future<void> loadMigrants({
    int page = 1,
    int limit = 20,
    String? status,
    String? region,
    String? city,
    String? search,
  }) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final params = <String, String>{
        'skip': ((page - 1) * limit).toString(),
        'limit': limit.toString(),
      };

      if (status != null) params['status'] = status;
      if (region != null) params['region'] = region;
      if (city != null) params['city'] = city;
      if (search != null) params['search'] = search;

      final response = await ApiService.get('/migrants', params: params);

      final items = response['items'];
      final migrants = items is List
          ? items.map((item) => MigrantShort.fromJson(item)).toList()
          : <MigrantShort>[];

      state = MigrantsState(
        migrants: migrants,
        expiringSoon: state.expiringSoon,
        overstayed: state.overstayed,
        total: int.tryParse(response['total']?.toString() ?? '0') ?? 0,
        page: int.tryParse(response['page']?.toString() ?? '1') ?? 1,
        pageSize: int.tryParse(response['page_size']?.toString() ?? '20') ?? 20,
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

  /// Загрузка мигрантов с истекающим сроком
  Future<void> loadExpiringSoon({int days = 7}) async {
    try {
      final response = await ApiService.get('/migrants/expiring-soon', params: {'days': days.toString()});

      final items = response is List ? response : [];
      final migrants = items is List<Object?>
          ? items.whereType<Map<String, dynamic>>().map((item) => MigrantShort.fromJson(item)).toList()
          : <MigrantShort>[];

      state = state.copyWith(
        expiringSoon: migrants,
      );
    } catch (e) {
      // Игнорируем ошибки для дополнительного запроса
    }
  }

  /// Загрузка просроченных мигрантов
  Future<void> loadOverstayed() async {
    try {
      final response = await ApiService.get('/migrants/overstayed');
      
      final migrants = (response as List)
          .map((item) => MigrantShort.fromJson(item))
          .toList();

      state = state.copyWith(
        overstayed: migrants,
      );
    } catch (e) {
      // Игнорируем ошибки для дополнительного запроса
    }
  }

  /// Загрузка деталей мигранта
  Future<Migrant?> loadMigrantDetail(int id) async {
    try {
      final response = await ApiService.get('/migrants/$id');
      return Migrant.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  /// Поиск мигрантов
  Future<void> searchMigrants(String query) async {
    if (query.isEmpty) {
      await loadMigrants();
      return;
    }

    state = state.copyWith(isLoading: true);

    try {
      final response = await ApiService.get('/migrants', params: {'search': query});

      final items = response['items'];
      final migrants = items is List
          ? items.map((item) => MigrantShort.fromJson(item)).toList()
          : <MigrantShort>[];

      state = MigrantsState(
        migrants: migrants,
        expiringSoon: [],
        overstayed: [],
        total: int.tryParse(response['total']?.toString() ?? '0') ?? 0,
        page: int.tryParse(response['page']?.toString() ?? '1') ?? 1,
        pageSize: int.tryParse(response['page_size']?.toString() ?? '20') ?? 20,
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

  /// Обновление статуса мигранта
  Future<void> updateMigrantStatus(int id, String status, String? reason) async {
    try {
      await ApiService.put('/migrants/$id', {
        'status': status,
        'status_reason': reason,
      });

      // Обновляем список
      await loadMigrants();
    } catch (e) {
      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }

  /// Очистка
  void clear() {
    state = MigrantsState.initial();
  }
}

/// Состояние списка мигрантов
class MigrantsState {
  final List<MigrantShort> migrants;
  final List<MigrantShort> expiringSoon;
  final List<MigrantShort> overstayed;
  final int total;
  final int page;
  final int pageSize;
  final bool isLoading;
  final String? error;

  MigrantsState({
    required this.migrants,
    required this.expiringSoon,
    required this.overstayed,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.isLoading,
    this.error,
  });

  factory MigrantsState.initial() {
    return MigrantsState(
      migrants: [],
      expiringSoon: [],
      overstayed: [],
      total: 0,
      page: 1,
      pageSize: 20,
      isLoading: false,
      error: null,
    );
  }

  MigrantsState copyWith({
    List<MigrantShort>? migrants,
    List<MigrantShort>? expiringSoon,
    List<MigrantShort>? overstayed,
    int? total,
    int? page,
    int? pageSize,
    bool? isLoading,
    String? error,
  }) {
    return MigrantsState(
      migrants: migrants ?? this.migrants,
      expiringSoon: expiringSoon ?? this.expiringSoon,
      overstayed: overstayed ?? this.overstayed,
      total: total ?? this.total,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

/// Провайдер
final migrantsProvider = StateNotifierProvider<MigrantsNotifier, MigrantsState>((ref) {
  return MigrantsNotifier();
});
