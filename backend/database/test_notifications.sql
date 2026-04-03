-- Тестовые уведомления для демонстрации
USE migrcontrol;

-- Уведомление о выезде (высокий приоритет)
INSERT INTO notifications (user_id, migrant_id, title, message, priority, type, created_at)
SELECT 
  1,
  id,
  'Срок выезда истекает',
  CONCAT('Мигрант ', full_name, ' должен покинуть страну в течение 24 часов'),
  'high',
  'departure_reminder',
  NOW() - INTERVAL 30 MINUTE
FROM migrants WHERE id = 1;

-- Уведомление о визе (средний приоритет)
INSERT INTO notifications (user_id, migrant_id, title, message, priority, type, created_at)
SELECT 
  1,
  id,
  'Напоминание о визе',
  CONCAT('Виза мигранта ', full_name, ' истекает через 2 недели'),
  'medium',
  'visa_expiry',
  NOW() - INTERVAL 2 HOUR
FROM migrants WHERE id = 2;

-- Уведомление о назначении (средний приоритет)
INSERT INTO notifications (user_id, migrant_id, title, message, priority, type, created_at)
SELECT 
  1,
  id,
  'Новый мигрант назначен',
  CONCAT('Вам назначен мигрант: ', full_name),
  'medium',
  'assignment',
  NOW() - INTERVAL 5 HOUR
FROM migrants WHERE id = 3;

-- Системное уведомление (низкий приоритет)
INSERT INTO notifications (user_id, title, message, priority, type, created_at)
VALUES 
  (1, 'Ежедневный отчёт', 'Не забудьте сдать ежедневный отчёт до 18:00', 'low', 'system', NOW() - INTERVAL 1 DAY);

-- Уведомление о просрочке (высокий приоритет)
INSERT INTO notifications (user_id, migrant_id, title, message, priority, type, created_at)
SELECT 
  1,
  id,
  'Просроченный срок выезда',
  CONCAT('Мигрант ', full_name, ' не покинул страну в срок'),
  'high',
  'departure_reminder',
  NOW() - INTERVAL 2 DAY
FROM migrants WHERE id = 4;

-- Проверка созданных уведомлений
SELECT 
  n.id,
  n.title,
  n.message,
  n.priority,
  n.type,
  n.is_read,
  n.created_at,
  m.full_name as migrant_name
FROM notifications n
LEFT JOIN migrants m ON n.migrant_id = m.id
WHERE n.user_id = 1
ORDER BY n.created_at DESC;
