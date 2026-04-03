import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

import '../../providers/reports_provider.dart';
import '../../providers/migrants_provider.dart';
import '../../widgets/photo_preview.dart';

/// Экран создания отчёта (отработки)
class ReportCreateScreen extends ConsumerStatefulWidget {
  final String? migrantId;

  const ReportCreateScreen({super.key, this.migrantId});

  @override
  ConsumerState<ReportCreateScreen> createState() => _ReportCreateScreenState();
}

class _ReportCreateScreenState extends ConsumerState<ReportCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  
  int? _selectedMigrantId;
  String _selectedStatus = 'found';
  DateTime _visitDate = DateTime.now();
  TimeOfDay _visitTime = TimeOfDay.now();
  String? _addressVisited;
  String? _comment;
  bool _followUpRequired = false;
  DateTime? _followUpDate;

  final _addressController = TextEditingController();
  final _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.migrantId != null) {
      _selectedMigrantId = int.tryParse(widget.migrantId!);
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reportsState = ref.watch(reportsProvider);
    final migrantsState = ref.watch(migrantsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Отработка'),
        actions: [
          if (reportsState.isSubmitting)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Выбор мигранта
            if (_selectedMigrantId == null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Мигрант',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (migrantsState.isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (migrantsState.migrants.isEmpty)
                        Text(
                          'Нет доступных мигрантов. Создайте отчёт через экран мигранта.',
                          style: TextStyle(color: Colors.grey[600]),
                        )
                      else
                        DropdownButtonFormField<int>(
                          value: _selectedMigrantId,
                          decoration: const InputDecoration(
                            labelText: 'Выберите мигранта',
                            border: OutlineInputBorder(),
                          ),
                          items: migrantsState.migrants
                              .map((migrant) => DropdownMenuItem(
                                    value: migrant.id,
                                    child: Text(
                                      migrant.fullName,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedMigrantId = value;
                            });
                          },
                          validator: (value) {
                            if (value == null) {
                              return 'Выберите мигранта';
                            }
                            return null;
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Статус
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Статус отработки',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _StatusChip(
                          label: 'Найден',
                          status: 'found',
                          color: Colors.green,
                          isSelected: _selectedStatus == 'found',
                          onTap: () => setState(() => _selectedStatus = 'found'),
                        ),
                        _StatusChip(
                          label: 'Не найден',
                          status: 'not_found',
                          color: Colors.orange,
                          isSelected: _selectedStatus == 'not_found',
                          onTap: () => setState(() => _selectedStatus = 'not_found'),
                        ),
                        _StatusChip(
                          label: 'Покинул страну',
                          status: 'departed',
                          color: Colors.blue,
                          isSelected: _selectedStatus == 'departed',
                          onTap: () => setState(() => _selectedStatus = 'departed'),
                        ),
                        _StatusChip(
                          label: 'Задержан',
                          status: 'detained',
                          color: Colors.red,
                          isSelected: _selectedStatus == 'detained',
                          onTap: () => setState(() => _selectedStatus = 'detained'),
                        ),
                        _StatusChip(
                          label: 'Адрес изменён',
                          status: 'address_changed',
                          color: Colors.purple,
                          isSelected: _selectedStatus == 'address_changed',
                          onTap: () => setState(() => _selectedStatus = 'address_changed'),
                        ),
                        _StatusChip(
                          label: 'Другое',
                          status: 'other',
                          color: Colors.grey,
                          isSelected: _selectedStatus == 'other',
                          onTap: () => setState(() => _selectedStatus = 'other'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Дата и время посещения
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Дата и время посещения',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectDate(context),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Дата',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.calendar_today),
                              ),
                              child: Text(
                                DateFormat('dd.MM.yyyy').format(_visitDate),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: () => _selectTime(context),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Время',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.access_time),
                              ),
                              child: Text(
                                _visitTime.format(context),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Адрес
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Адрес посещения',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressController,
                      decoration: const InputDecoration(
                        labelText: 'Адрес',
                        hintText: 'г. Алматы, ул. Примерная, 123',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.location_on),
                      ),
                      onChanged: (value) => _addressVisited = value,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Фотофиксация
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Фотофиксация',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _pickPhoto(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Камера'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _pickPhoto(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Галерея'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Предпросмотр фото
                    if (reportsState.selectedPhotos.isNotEmpty)
                      SizedBox(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: reportsState.selectedPhotos.length,
                          itemBuilder: (context, index) {
                            return PhotoPreview(
                              photoPath: reportsState.selectedPhotos[index].path,
                              onRemove: () =>
                                  ref.read(reportsProvider.notifier).removeSelectedPhoto(index),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Комментарий
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Комментарий',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _commentController,
                      decoration: const InputDecoration(
                        labelText: 'Комментарий к отработке',
                        hintText: 'Введите подробности визита...',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                      maxLines: 4,
                      onChanged: (value) => _comment = value,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Требуется ли дальнейшая работа
            Card(
              child: CheckboxListTile(
                title: const Text('Требуется дальнейшая отработка'),
                subtitle: const Text('Отметьте, если нужен повторный визит'),
                value: _followUpRequired,
                onChanged: (value) {
                  setState(() {
                    _followUpRequired = value ?? false;
                    if (!_followUpRequired) {
                      _followUpDate = null;
                    }
                  });
                },
              ),
            ),

            if (_followUpRequired) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Дата следующей отработки',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () => _selectFollowUpDate(context),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Дата',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.event),
                          ),
                          child: Text(
                            _followUpDate != null
                                ? DateFormat('dd.MM.yyyy').format(_followUpDate!)
                                : 'Выберите дату',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Кнопка "Отработано"
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: reportsState.isSubmitting ? null : _submitReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: reportsState.isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Отработано',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  /// Выбор даты
  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _visitDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() {
        _visitDate = picked;
      });
    }
  }

  /// Выбор времени
  Future<void> _selectTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _visitTime,
    );
    if (picked != null) {
      setState(() {
        _visitTime = picked;
      });
    }
  }

  /// Выбор даты следующей отработки
  Future<void> _selectFollowUpDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _followUpDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _followUpDate = picked;
      });
    }
  }

  /// Выбор фото
  Future<void> _pickPhoto(ImageSource source) async {
    if (source == ImageSource.camera) {
      await ref.read(reportsProvider.notifier).pickPhotoFromCamera();
    } else {
      await ref.read(reportsProvider.notifier).pickPhotoFromGallery();
    }
  }

  /// Отправка отчёта
  Future<void> _submitReport() async {
    if (_selectedMigrantId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите мигранта')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Объединяем дату и время
    final visitDateTime = DateTime(
      _visitDate.year,
      _visitDate.month,
      _visitDate.day,
      _visitTime.hour,
      _visitTime.minute,
    );

    try {
      await ref.read(reportsProvider.notifier).createReport(
            migrantId: _selectedMigrantId!,
            migrantStatus: _selectedStatus,
            visitDate: visitDateTime,
            addressVisited: _addressVisited,
            comment: _comment,
            followUpRequired: _followUpRequired,
            followUpDate: _followUpDate,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Отчёт успешно создан'),
            backgroundColor: Colors.green,
          ),
        );
        context.pop();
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
    }
  }
}

/// Виджет чипа статуса
class _StatusChip extends StatelessWidget {
  final String label;
  final String status;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatusChip({
    required this.label,
    required this.status,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTap(),
      selectedColor: color.withOpacity(0.2),
      checkmarkColor: color,
      labelStyle: TextStyle(
        color: isSelected ? color : Colors.grey[700],
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? color : Colors.grey[300]!,
        width: isSelected ? 2 : 1,
      ),
    );
  }
}
