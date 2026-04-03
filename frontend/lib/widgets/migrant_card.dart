import 'package:flutter/material.dart';

/// Карточка мигранта для списка
class MigrantCard extends StatelessWidget {
  final dynamic migrant;
  final VoidCallback? onTap;

  const MigrantCard({
    super.key,
    required this.migrant,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final daysUntilDeparture = _calculateDaysUntilDeparture(migrant.departureDeadline);
    final isOverdue = daysUntilDeparture < 0;
    final statusColor = _getStatusColor(migrant.status, isOverdue);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Аватар/Инициалы
                  CircleAvatar(
                    backgroundColor: statusColor.withOpacity(0.2),
                    radius: 24,
                    child: Text(
                      _getInitials(migrant.fullName),
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  
                  // Информация
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          migrant.fullName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              migrant.nationality,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(width: 8),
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
                                _getStatusText(migrant.status),
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // Срок выезда
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Icon(
                        isOverdue ? Icons.error : Icons.event,
                        color: isOverdue ? Colors.red : Colors.orange,
                        size: 20,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isOverdue
                            ? 'Просрочено'
                            : '$daysUntilDeparture дн.',
                        style: TextStyle(
                          color: isOverdue ? Colors.red : Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 8),
              
              // Дополнительная информация
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      migrant.address ?? 'Адрес не указан',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: Colors.grey[400],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getInitials(String fullName) {
    final parts = fullName.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty) {
      return parts[0].substring(0, 1).toUpperCase();
    }
    return '?';
  }

  int _calculateDaysUntilDeparture(DateTime deadline) {
    final now = DateTime.now();
    final difference = deadline.difference(now);
    return difference.inDays;
  }

  Color _getStatusColor(String status, bool isOverdue) {
    if (isOverdue) return Colors.red;
    
    switch (status) {
      case 'active':
        return Colors.green;
      case 'departed':
        return Colors.blue;
      case 'detained':
        return Colors.orange;
      case 'overstayed':
        return Colors.red;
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
      case 'detained':
        return 'Задержан';
      case 'overstayed':
        return 'Просрочен';
      default:
        return 'Неизвестно';
    }
  }
}
