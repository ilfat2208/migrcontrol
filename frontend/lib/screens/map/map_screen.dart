import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/migrants_provider.dart';
import '../../models/migrant.dart';

/// Экран карты с отображением мигрантов
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final MapController _mapController = MapController();
  LatLng? _currentPosition;
  bool _isLocating = false;
  MigrantShort? _selectedMigrant;
  String? _error;

  // Координаты по умолчанию (Алматы)
  static const LatLng _defaultLocation = LatLng(43.2220, 76.8512);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMigrants();
    });
  }

  Future<void> _loadMigrants() async {
    try {
      await ref.read(migrantsProvider.notifier).loadMigrants(limit: 100);
    } catch (e) {
      setState(() => _error = 'Ошибка загрузки: $e');
    }
  }

  /// Определение текущей геопозиции
  Future<void> _getCurrentLocation() async {
    setState(() => _isLocating = true);

    try {
      var status = await Geolocator.checkPermission();
      if (status == LocationPermission.denied) {
        status = await Geolocator.requestPermission();
      }

      if (status == LocationPermission.denied ||
          status == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Разрешение на геопозицию отклонено')),
          );
        }
        setState(() => _isLocating = false);
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
      });

      _mapController.move(_currentPosition!, 15.0);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Геопозиция определена'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLocating = false);
    }
  }

  /// Построение маршрута
  Future<void> _buildRoute(MigrantShort migrant) async {
    if (migrant.latitude == null || migrant.longitude == null) return;

    final destLat = migrant.latitude!;
    final destLng = migrant.longitude!;

    final googleMapsUrl =
        'https://www.google.com/maps/dir/?api=1&destination=$destLat,$destLng';
    final yandexUrl =
        'https://yandex.ru/maps/?rtext=~$destLat,$destLng&rtt=auto';

    if (await canLaunchUrl(Uri.parse(googleMapsUrl))) {
      await launchUrl(Uri.parse(googleMapsUrl), mode: LaunchMode.externalApplication);
    } else if (await canLaunchUrl(Uri.parse(yandexUrl))) {
      await launchUrl(Uri.parse(yandexUrl), mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final migrantsState = ref.watch(migrantsProvider);
    final migrantsWithCoords = migrantsState.migrants
        .where((m) => m.latitude != null && m.longitude != null)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Карта'),
        actions: [
          // Кнопка геолокации
          IconButton(
            icon: _isLocating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            onPressed: _getCurrentLocation,
            tooltip: 'Моё местоположение',
          ),
          // Кнопка списка
          if (migrantsWithCoords.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.list),
              onPressed: () => _showMigrantsList(migrantsWithCoords),
              tooltip: 'Мигранты (${migrantsWithCoords.length})',
            ),
        ],
      ),
      body: Stack(
        children: [
          // Карта
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _defaultLocation,
              initialZoom: 12.0,
              onTap: (_, __) => setState(() => _selectedMigrant = null),
            ),
            children: [
              // Тайлы OpenStreetMap
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.migrcontrol.app',
                maxZoom: 19,
              ),

              // Маркеры мигрантов
              MarkerLayer(
                markers: migrantsWithCoords
                    .map((m) => Marker(
                          width: 50.0,
                          height: 50.0,
                          point: LatLng(m.latitude!, m.longitude!),
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedMigrant = m),
                            child: Container(
                              decoration: BoxDecoration(
                                color: _getStatusColor(m.status).withOpacity(0.2),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _getStatusColor(m.status),
                                  width: 3,
                                ),
                              ),
                              child: Center(
                                child: Icon(
                                  Icons.person,
                                  color: _getStatusColor(m.status),
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              ),

              // Маркер текущей позиции
              if (_currentPosition != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      width: 40.0,
                      height: 40.0,
                      point: _currentPosition!,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.blue,
                        size: 40,
                      ),
                    ),
                  ],
                ),

              // Линия маршрута
              if (_selectedMigrant != null &&
                  _selectedMigrant!.latitude != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [
                        _currentPosition ?? _defaultLocation,
                        LatLng(
                          _selectedMigrant!.latitude!,
                          _selectedMigrant!.longitude!,
                        ),
                      ],
                      color: Colors.blue,
                      strokeWidth: 4.0,
                    ),
                  ],
                ),
            ],
          ),

          // Индикатор загрузки
          if (migrantsState.isLoading)
            const Center(child: CircularProgressIndicator()),

          // Ошибка
          if (_error != null)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Card(
                color: Colors.red[100],
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.error, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _error = null),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Информационная панель
          if (_selectedMigrant != null) _buildMigrantInfoPanel(),

          // Кнопка маршрута
          if (_selectedMigrant != null)
            Positioned(
              bottom: 100,
              right: 16,
              child: FloatingActionButton(
                heroTag: 'route',
                mini: true,
                backgroundColor: Colors.blue,
                onPressed: () => _buildRoute(_selectedMigrant!),
                tooltip: 'Построить маршрут',
                child: const Icon(Icons.directions),
              ),
            ),
        ],
      ),
    );
  }

  /// Информационная панель мигранта
  Widget _buildMigrantInfoPanel() {
    if (_selectedMigrant == null) return const SizedBox.shrink();

    final m = _selectedMigrant!;
    final statusColor = _getStatusColor(m.status);
    final statusText = _getStatusText(m.status);

    return Positioned(
      bottom: 16,
      left: 16,
      right: 80,
      child: Card(
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.fullName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _selectedMigrant = null),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (m.address != null && m.address!.isNotEmpty)
                Row(
                  children: [
                    Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        m.address!,
                        style: TextStyle(color: Colors.grey[700], fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.event, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    'Выезд до: ${_formatDate(m.departureDeadline)}',
                    style: TextStyle(color: Colors.grey[700], fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _buildRoute(m),
                      icon: const Icon(Icons.directions),
                      label: const Text('Маршрут'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blue,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Список мигрантов
  void _showMigrantsList(List<MigrantShort> migrants) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, controller) => Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
              ),
              child: Row(
                children: [
                  const Text(
                    'Мигранты на карте',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Text(
                    '${migrants.length}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 14),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: controller,
                itemCount: migrants.length,
                itemBuilder: (context, index) {
                  final m = migrants[index];
                  final statusColor = _getStatusColor(m.status);

                  return ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.person, color: statusColor),
                    ),
                    title: Text(m.fullName, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(m.address ?? 'Адрес не указан', maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Chip(
                      label: Text(
                        _getStatusText(m.status),
                        style: const TextStyle(color: Colors.white, fontSize: 11),
                      ),
                      backgroundColor: statusColor,
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _selectedMigrant = m);
                      _mapController.move(
                        LatLng(m.latitude!, m.longitude!),
                        16.0,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active':
        return Colors.green;
      case 'departed':
        return Colors.blue;
      case 'overstayed':
        return Colors.red;
      case 'detained':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'active':
        return 'Активен';
      case 'departed':
        return 'Покинул';
      case 'overstayed':
        return 'Просрочил';
      case 'detained':
        return 'Задержан';
      default:
        return status;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = date.difference(now).inDays;

    if (difference < 0) {
      return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year} (просрочено)';
    } else if (difference == 0) {
      return 'Сегодня';
    } else if (difference <= 7) {
      return 'Через $difference дн.';
    } else {
      return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
    }
  }
}
