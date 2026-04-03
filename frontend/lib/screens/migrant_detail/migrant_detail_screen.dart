import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../providers/migrants_provider.dart';
import '../../models/migrant.dart';

/// Экран деталей мигранта
class MigrantDetailScreen extends ConsumerWidget {
  final String migrantId;

  const MigrantDetailScreen({super.key, required this.migrantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final migrantAsync = ref.watch(migrantsProvider.notifier).loadMigrantDetail(int.parse(migrantId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Информация о мигранте'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              // Редактирование
            },
          ),
        ],
      ),
      body: FutureBuilder<Migrant?>(
        future: migrantAsync,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Ошибка загрузки данных',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          }

          final migrant = snapshot.data!;
          return _MigrantDetailContent(migrant: migrant);
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/report/create?migrant_id=$migrantId'),
        icon: const Icon(Icons.add_a_photo),
        label: const Text('Отчёт'),
      ),
    );
  }
}

class _MigrantDetailContent extends StatelessWidget {
  final Migrant migrant;

  const _MigrantDetailContent({required this.migrant});

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd.MM.yyyy');
    final daysUntilDeparture = migrant.daysUntilDeparture;
    final isOverdue = migrant.isOverdue;

    return RefreshIndicator(
      onRefresh: () async {
        // Обновление данных
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Карточка статуса
          _StatusCard(
            status: migrant.status,
            daysUntilDeparture: daysUntilDeparture,
            isOverdue: isOverdue,
          ),
          const SizedBox(height: 16),

          // Основная информация
          _InfoSection(
            title: 'Основная информация',
            icon: Icons.person,
            children: [
              _InfoRow(
                label: 'ФИО',
                value: migrant.fullName,
              ),
              _InfoRow(
                label: 'Гражданство',
                value: migrant.nationality,
              ),
              _InfoRow(
                label: 'Паспорт',
                value: migrant.passportNumber,
              ),
              if (migrant.birthDate != null)
                _InfoRow(
                  label: 'Дата рождения',
                  value: dateFormat.format(migrant.birthDate!),
                ),
              if (migrant.gender != null)
                _InfoRow(
                  label: 'Пол',
                  value: migrant.gender == 'M' ? 'Мужской' : 'Женский',
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Виза/Разрешение
          _InfoSection(
            title: 'Виза / Разрешение',
            icon: Icons.credit_card,
            children: [
              if (migrant.visaType != null)
                _InfoRow(
                  label: 'Тип визы',
                  value: migrant.visaType!,
                ),
              if (migrant.visaNumber != null)
                _InfoRow(
                  label: 'Номер визы',
                  value: migrant.visaNumber!,
                ),
              _InfoRow(
                label: 'Действует до',
                value: dateFormat.format(migrant.visaExpiryDate),
                valueColor: migrant.visaExpiryDate.isBefore(DateTime.now().add(const Duration(days: 30)))
                    ? Colors.red
                    : null,
              ),
              _InfoRow(
                label: 'Выезд до',
                value: dateFormat.format(migrant.departureDeadline),
                valueColor: isOverdue ? Colors.red : (daysUntilDeparture <= 3 ? Colors.orange : null),
              ),
              if (isOverdue)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Chip(
                    label: Text('Просрочено на ${-daysUntilDeparture} дн.'),
                    backgroundColor: Colors.red[100],
                    labelStyle: const TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Адрес
          if (migrant.address != null) ...[
            _InfoSection(
              title: 'Адрес',
              icon: Icons.location_on,
              children: [
                _InfoRow(
                  label: 'Адрес',
                  value: migrant.address!,
                  isMultiline: true,
                ),
                if (migrant.city != null)
                  _InfoRow(
                    label: 'Город',
                    value: migrant.city!,
                  ),
                if (migrant.region != null)
                  _InfoRow(
                    label: 'Регион',
                    value: migrant.region!,
                  ),
                if (migrant.latitude != null && migrant.longitude != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.map),
                    title: const Text('Показать на карте'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      // Открыть карту
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // Контакты
          if (migrant.phone != null || migrant.email != null) ...[
            _InfoSection(
              title: 'Контакты',
              icon: Icons.phone,
              children: [
                if (migrant.phone != null)
                  _InfoRow(
                    label: 'Телефон',
                    value: migrant.phone!,
                  ),
                if (migrant.email != null)
                  _InfoRow(
                    label: 'Email',
                    value: migrant.email!,
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // Заметки
          if (migrant.notes != null && migrant.notes!.isNotEmpty) ...[
            _InfoSection(
              title: 'Заметки',
              icon: Icons.note,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    migrant.notes!,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // Кнопки действий
          _ActionButtons(migrant: migrant),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final String status;
  final int daysUntilDeparture;
  final bool isOverdue;

  const _StatusCard({
    required this.status,
    required this.daysUntilDeparture,
    required this.isOverdue,
  });

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    String statusText;

    switch (status) {
      case 'active':
        statusColor = isOverdue ? Colors.red : (daysUntilDeparture <= 3 ? Colors.orange : Colors.green);
        statusText = isOverdue ? 'Просрочен' : 'Активен';
        break;
      case 'departed':
        statusColor = Colors.blue;
        statusText = 'Покинул страну';
        break;
      case 'detained':
        statusColor = Colors.orange;
        statusText = 'Задержан';
        break;
      case 'overstayed':
        statusColor = Colors.red;
        statusText = 'Просрочен';
        break;
      default:
        statusColor = Colors.grey;
        statusText = 'Неизвестно';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isOverdue ? Icons.error : Icons.check_circle,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
                const SizedBox(height: 4),
                if (!isOverdue && status == 'active')
                  Text(
                    'Дней до выезда: $daysUntilDeparture',
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 14,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _InfoSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Theme.of(context).primaryColor),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isMultiline;
  final Color? valueColor;

  const _InfoRow({
    required this.label,
    required this.value,
    this.isMultiline = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: valueColor,
              ),
              maxLines: isMultiline ? 3 : 1,
              overflow: isMultiline ? null : TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final Migrant migrant;

  const _ActionButtons({required this.migrant});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: () {
            // Построить маршрут
          },
          icon: const Icon(Icons.directions),
          label: const Text('Построить маршрут'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {
            // Позвонить
          },
          icon: const Icon(Icons.phone),
          label: const Text('Позвонить'),
        ),
        const SizedBox(height: 8),
        if (migrant.status == 'active') ...[
          OutlinedButton.icon(
            onPressed: () {
              // Отметить как отработанного
            },
            icon: const Icon(Icons.done),
            label: const Text('Отметить как отработанного'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.green,
            ),
          ),
        ],
      ],
    );
  }
}
