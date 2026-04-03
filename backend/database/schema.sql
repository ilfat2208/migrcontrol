-- ================================================================
-- MigrControl Database Schema
-- База данных для системы контроля мигрантов МВД РК
-- ================================================================

SET SQL_MODE = "STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO";
SET NAMES utf8mb4;

-- ================================================================
-- Создание базы данных
-- ================================================================
CREATE DATABASE IF NOT EXISTS migrcontrol 
    CHARACTER SET utf8mb4 
    COLLATE utf8mb4_unicode_ci;

USE migrcontrol;

-- ================================================================
-- Таблица пользователей (участковые полицейские)
-- ================================================================
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(100) NOT NULL COMMENT 'ФИО участкового',
    employee_id VARCHAR(20) UNIQUE NOT NULL COMMENT 'Табельный номер',
    department VARCHAR(100) NOT NULL COMMENT 'Подразделение МВД',
    region VARCHAR(50) NOT NULL COMMENT 'Регион обслуживания',
    phone VARCHAR(20) COMMENT 'Служебный телефон',
    email VARCHAR(100) COMMENT 'Служебный email',
    avatar_path VARCHAR(255) COMMENT 'Путь к фото профиля',
    auth_token VARCHAR(500) COMMENT 'Текущий токен авторизации',
    token_expires_at DATETIME COMMENT 'Срок действия токена',
    is_active BOOLEAN DEFAULT TRUE COMMENT 'Активен ли пользователь',
    is_admin BOOLEAN DEFAULT FALSE COMMENT 'Администратор системы',
    last_login_at DATETIME COMMENT 'Последний вход',
    last_activity_at DATETIME COMMENT 'Последняя активность',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    INDEX idx_username (username),
    INDEX idx_employee_id (employee_id),
    INDEX idx_department (department),
    INDEX idx_region (region),
    INDEX idx_is_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- Таблица мигрантов (граждане, обязанные покинуть страну)
-- ================================================================
CREATE TABLE IF NOT EXISTS migrants (
    id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL COMMENT 'ФИО мигранта',
    nationality VARCHAR(50) NOT NULL COMMENT 'Гражданство',
    passport_number VARCHAR(30) NOT NULL COMMENT 'Номер паспорта',
    passport_country VARCHAR(50) COMMENT 'Страна выдачи паспорта',
    birth_date DATE COMMENT 'Дата рождения',
    gender ENUM('M', 'F') COMMENT 'Пол',
    visa_type VARCHAR(50) COMMENT 'Тип визы/разрешения',
    visa_number VARCHAR(50) COMMENT 'Номер визы/разрешения',
    visa_issue_date DATE COMMENT 'Дата выдачи визы',
    visa_expiry_date DATE NOT NULL COMMENT 'Дата окончания визы',
    departure_deadline DATE NOT NULL COMMENT 'Обязан покинуть до',
    status ENUM('active', 'departed', 'overstayed', 'detained', 'unknown') 
        DEFAULT 'active' COMMENT 'Статус мигранта',
    status_reason TEXT COMMENT 'Причина изменения статуса',
    
    -- Адрес и геолокация
    address VARCHAR(255) COMMENT 'Адрес регистрации/пребывания',
    city VARCHAR(100) COMMENT 'Город',
    region VARCHAR(100) COMMENT 'Регион',
    latitude DECIMAL(10, 8) COMMENT 'Широта',
    longitude DECIMAL(11, 8) COMMENT 'Долгота',
    address_accuracy ENUM('exact', 'building', 'street', 'city', 'approximate') 
        DEFAULT 'approximate' COMMENT 'Точность геолокации',
    
    -- Контактные данные
    phone VARCHAR(20) COMMENT 'Телефон',
    email VARCHAR(100) COMMENT 'Email',
    
    -- Дополнительная информация
    photo_path VARCHAR(255) COMMENT 'Путь к фото',
    fingerprints BOOLEAN DEFAULT FALSE COMMENT 'Отпечатки пальцев взяты',
    notes TEXT COMMENT 'Заметки',
    
    -- Синхронизация с миграционной БД
    migration_db_id VARCHAR(50) UNIQUE COMMENT 'ID в миграционной БД МВД',
    last_sync_at DATETIME COMMENT 'Последняя синхронизация',
    
    -- Временные метки
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL COMMENT 'Дата удаления (soft delete)',
    
    INDEX idx_passport (passport_number),
    INDEX idx_status (status),
    INDEX idx_departure_deadline (departure_deadline),
    INDEX idx_visa_expiry (visa_expiry_date),
    INDEX idx_region (region),
    INDEX idx_city (city),
    INDEX idx_migration_db_id (migration_db_id),
    INDEX idx_coordinates (latitude, longitude)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- Таблица распределения мигрантов по участковым
-- ================================================================
CREATE TABLE IF NOT EXISTS migrant_assignments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    migrant_id INT NOT NULL,
    user_id INT NOT NULL,
    assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'Дата назначения',
    assigned_by INT COMMENT 'Кем назначен',
    is_active BOOLEAN DEFAULT TRUE COMMENT 'Актуальное назначение',
    notes TEXT COMMENT 'Комментарий к назначению',
    
    FOREIGN KEY (migrant_id) REFERENCES migrants(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (assigned_by) REFERENCES users(id) ON DELETE SET NULL,
    
    UNIQUE KEY unique_active_assignment (migrant_id, is_active),
    INDEX idx_migrant (migrant_id),
    INDEX idx_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- Таблица уведомлений
-- ================================================================
CREATE TABLE IF NOT EXISTS notifications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    migrant_id INT COMMENT 'Связанный мигрант',
    title VARCHAR(200) NOT NULL COMMENT 'Заголовок уведомления',
    message TEXT NOT NULL COMMENT 'Текст уведомления',
    priority ENUM('high', 'medium', 'low') NOT NULL DEFAULT 'medium' 
        COMMENT 'Приоритет уведомления',
    type ENUM('departure_reminder', 'visa_expiry', 'report_required', 
              'assignment', 'system', 'custom') NOT NULL 
        COMMENT 'Тип уведомления',
    is_read BOOLEAN DEFAULT FALSE COMMENT 'Прочитано',
    read_at DATETIME COMMENT 'Время прочтения',
    action_url VARCHAR(255) COMMENT 'Ссылка для действия',
    push_sent BOOLEAN DEFAULT FALSE COMMENT 'Push отправлен',
    push_sent_at DATETIME COMMENT 'Время отправки push',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (migrant_id) REFERENCES migrants(id) ON DELETE SET NULL,
    
    INDEX idx_user (user_id),
    INDEX idx_migrant (migrant_id),
    INDEX idx_priority (priority),
    INDEX idx_is_read (is_read),
    INDEX idx_type (type),
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- Таблица отчётов (отработки)
-- ================================================================
CREATE TABLE IF NOT EXISTS reports (
    id INT AUTO_INCREMENT PRIMARY KEY,
    migrant_id INT NOT NULL,
    user_id INT NOT NULL,
    migrant_status ENUM('found', 'not_found', 'departed', 'detained', 
                        'address_changed', 'other') NOT NULL 
        COMMENT 'Результат отработки',
    visit_date DATETIME NOT NULL COMMENT 'Дата и время посещения',
    address_visited VARCHAR(255) COMMENT 'Посещённый адрес',
    coordinates_lat DECIMAL(10, 8) COMMENT 'Широта места посещения',
    coordinates_lng DECIMAL(11, 8) COMMENT 'Долгота места посещения',
    comment TEXT COMMENT 'Комментарий участкового',
    photos JSON COMMENT 'Массив путей к фотографиям',
    documents JSON COMMENT 'Массив путей к сканам документов',
    audio_recording_path VARCHAR(255) COMMENT 'Путь к аудио записи',
    witness_info TEXT COMMENT 'Информация о свидетелях',
    follow_up_required BOOLEAN DEFAULT FALSE COMMENT 'Требуется повторная отработка',
    follow_up_date DATE COMMENT 'Дата повторной отработки',
    is_verified BOOLEAN DEFAULT FALSE COMMENT 'Проверено руководством',
    verified_by INT COMMENT 'Кем проверено',
    verified_at DATETIME COMMENT 'Время проверки',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    FOREIGN KEY (migrant_id) REFERENCES migrants(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (verified_by) REFERENCES users(id) ON DELETE SET NULL,
    
    INDEX idx_migrant (migrant_id),
    INDEX idx_user (user_id),
    INDEX idx_status (migrant_status),
    INDEX idx_visit_date (visit_date),
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- Таблица шаблонов переводов
-- ================================================================
CREATE TABLE IF NOT EXISTS translation_templates (
    id INT AUTO_INCREMENT PRIMARY KEY,
    category VARCHAR(50) NOT NULL COMMENT 'Категория фразы',
    name VARCHAR(100) NOT NULL COMMENT 'Название шаблона',
    text_ru TEXT NOT NULL COMMENT 'Текст на русском',
    text_kz TEXT COMMENT 'Текст на казахском',
    text_en TEXT COMMENT 'Текст на английском',
    text_uz TEXT COMMENT 'Текст на узбекском',
    text_ky TEXT COMMENT 'Текст на киргизском',
    text_tj TEXT COMMENT 'Текст на таджикском',
    is_active BOOLEAN DEFAULT TRUE,
    usage_count INT DEFAULT 0 COMMENT 'Счётчик использования',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    INDEX idx_category (category),
    INDEX idx_is_active (is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- Таблица истории переводов
-- ================================================================
CREATE TABLE IF NOT EXISTS translation_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    source_text TEXT NOT NULL COMMENT 'Исходный текст',
    translated_text TEXT NOT NULL COMMENT 'Переведённый текст',
    source_lang VARCHAR(10) DEFAULT 'ru' COMMENT 'Язык источника',
    target_lang VARCHAR(10) DEFAULT 'en' COMMENT 'Язык перевода',
    translation_method ENUM('text', 'voice', 'template') NOT NULL 
        COMMENT 'Метод перевода',
    service_used VARCHAR(50) COMMENT 'Использованный сервис перевода',
    confidence_score DECIMAL(3,2) COMMENT 'Уверенность перевода',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    
    INDEX idx_user (user_id),
    INDEX idx_source_lang (source_lang),
    INDEX idx_target_lang (target_lang),
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- Таблица аудита (логирование действий)
-- ================================================================
CREATE TABLE IF NOT EXISTS audit_logs (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id INT COMMENT 'Пользователь',
    action VARCHAR(100) NOT NULL COMMENT 'Действие',
    entity_type VARCHAR(50) COMMENT 'Тип сущности',
    entity_id INT COMMENT 'ID сущности',
    old_values JSON COMMENT 'Старые значения',
    new_values JSON COMMENT 'Новые значения',
    ip_address VARCHAR(45) COMMENT 'IP-адрес',
    user_agent VARCHAR(500) COMMENT 'User-Agent',
    request_path VARCHAR(255) COMMENT 'Путь запроса',
    request_method VARCHAR(10) COMMENT 'Метод запроса',
    status_code INT COMMENT 'Код ответа',
    error_message TEXT COMMENT 'Сообщение об ошибке',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    
    INDEX idx_user (user_id),
    INDEX idx_action (action),
    INDEX idx_entity (entity_type, entity_id),
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- Таблица сессий пользователей
-- ================================================================
CREATE TABLE IF NOT EXISTS user_sessions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    session_token VARCHAR(500) UNIQUE NOT NULL,
    device_id VARCHAR(100) COMMENT 'ID устройства',
    device_name VARCHAR(100) COMMENT 'Название устройства',
    os_version VARCHAR(50) COMMENT 'Версия ОС',
    app_version VARCHAR(20) COMMENT 'Версия приложения',
    ip_address VARCHAR(45) COMMENT 'IP-адрес',
    is_active BOOLEAN DEFAULT TRUE,
    expires_at DATETIME NOT NULL,
    last_activity_at DATETIME,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    
    INDEX idx_user (user_id),
    INDEX idx_session_token (session_token),
    INDEX idx_is_active (is_active),
    INDEX idx_expires_at (expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- Таблица настроек системы
-- ================================================================
CREATE TABLE IF NOT EXISTS system_settings (
    id INT AUTO_INCREMENT PRIMARY KEY,
    setting_key VARCHAR(100) UNIQUE NOT NULL,
    setting_value TEXT NOT NULL,
    setting_type ENUM('string', 'number', 'boolean', 'json') DEFAULT 'string',
    description VARCHAR(255) COMMENT 'Описание настройки',
    is_public BOOLEAN DEFAULT FALSE COMMENT 'Доступна клиентам',
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    updated_by INT COMMENT 'Кем изменено',
    
    FOREIGN KEY (updated_by) REFERENCES users(id) ON DELETE SET NULL,
    
    INDEX idx_setting_key (setting_key),
    INDEX idx_is_public (is_public)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ================================================================
-- Начальные данные
-- ================================================================

-- Шаблоны переводов (базовые фразы)
INSERT INTO translation_templates (category, name, text_ru, text_kz, text_en, text_uz) VALUES
('greeting', 'Приветствие', 'Здравствуйте! Я участковый полицейский.', 'Сәлеметсіз бе! Мен учаскелік полицеймін.', 'Hello! I am a district police officer.', 'Assalomu alaykum! Men uchastkovoy politsiyachiman.'),
('greeting', 'Представление', 'Меня зовут...', 'Менің атым...', 'My name is...', 'Mening ismim...'),
('document_check', 'Проверка документов', 'Предъявите ваши документы, пожалуйста.', 'Құжаттарыңызды көрсетіңізші.', 'Show me your documents, please.', 'Hujjatlaringizni ko\'rsating, iltimos.'),
('document_check', 'Паспорт', 'Мне нужен ваш паспорт.', 'Маған паспортыңыз керек.', 'I need your passport.', 'Menga pasportingiz kerak.'),
('document_check', 'Виза', 'Покажите вашу визу.', 'Визаңызды көрсетіңіз.', 'Show me your visa.', 'Vizangizni ko\'rsating.'),
('departure', 'Выезд из страны', 'Вы должны покинуть страну в течение 3 дней.', 'Сіз 3 күн ішінде елден кетуіңіз керек.', 'You must leave the country within 3 days.', 'Siz 3 kun ichida mamlakatni tark etishingiz kerak.'),
('departure', 'Срок пребывания', 'Срок вашего пребывания истёк.', 'Сіздің болу мерзіміңіз аяқталды.', 'Your stay period has expired.', 'Sizning bo\'lish muddatingiz tugadi.'),
('address', 'Адрес', 'Где вы проживаете?', 'Сіз қайда тұрасыз?', 'Where do you live?', 'Siz qayerda yashaysiz?'),
('address', 'Регистрация', 'У вас есть регистрация?', 'Сізде тіркеу бар ма?', 'Do you have registration?', 'Sizda ro\'yxatdan o\'tish bormi?'),
('question', 'Понимаете?', 'Вы понимаете?', 'Сіз түсінесіз бе?', 'Do you understand?', 'Siz tushunasizmi?'),
('question', 'Есть вопросы?', 'У вас есть вопросы?', 'Сізде сұрақтар бар ма?', 'Do you have any questions?', 'Sizda savollar bormi?'),
('thank_you', 'Спасибо', 'Спасибо за сотрудничество.', 'Ынтымақтастық үшін рахмет.', 'Thank you for your cooperation.', 'Hamkorligingiz uchun rahmat.');

-- Настройки системы
INSERT INTO system_settings (setting_key, setting_value, setting_type, description, is_public) VALUES
('app_name', 'MigrControl', 'string', 'Название приложения', TRUE),
('app_version', '1.0.0', 'string', 'Версия приложения', TRUE),
('departure_warning_days', '3', 'number', 'За сколько дней предупреждать о выезде', FALSE),
('max_photo_size_mb', '5', 'number', 'Максимальный размер фото в МБ', FALSE),
('token_expiry_hours', '24', 'number', 'Срок действия токена в часах', FALSE),
('session_timeout_minutes', '30', 'number', 'Таймаут сессии в минутах', FALSE),
('translation_service', 'google', 'string', 'Сервис переводов (google/yandex/deepl)', FALSE),
('push_enabled', 'true', 'boolean', 'Включены ли push-уведомления', FALSE),
('fcm_project_id', '', 'string', 'Firebase project ID', FALSE),
('audit_log_retention_days', '365', 'number', 'Срок хранения логов в днях', FALSE);

-- ================================================================
-- Представления (Views)
-- ================================================================

-- Просроченные мигранты
CREATE OR REPLACE VIEW v_overstayed_migrants AS
SELECT 
    m.id,
    m.full_name,
    m.nationality,
    m.passport_number,
    m.departure_deadline,
    DATEDIFF(m.departure_deadline, CURDATE()) as days_overdue,
    m.status,
    m.address,
    u.full_name as assigned_officer,
    u.department
FROM migrants m
LEFT JOIN migrant_assignments ma ON m.id = ma.migrant_id AND ma.is_active = TRUE
LEFT JOIN users u ON ma.user_id = u.id
WHERE m.departure_deadline < CURDATE() 
  AND m.status IN ('active', 'unknown')
  AND m.deleted_at IS NULL
ORDER BY m.departure_deadline ASC;

-- Мигранты с истекающим сроком (следующие 7 дней)
CREATE OR REPLACE VIEW v_expiring_soon AS
SELECT 
    m.id,
    m.full_name,
    m.nationality,
    m.passport_number,
    m.departure_deadline,
    DATEDIFF(m.departure_deadline, CURDATE()) as days_remaining,
    m.status,
    m.address,
    u.full_name as assigned_officer
FROM migrants m
LEFT JOIN migrant_assignments ma ON m.id = ma.migrant_id AND ma.is_active = TRUE
LEFT JOIN users u ON ma.user_id = u.id
WHERE m.departure_deadline BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 7 DAY)
  AND m.deleted_at IS NULL
ORDER BY m.departure_deadline ASC;

-- Статистика по участковым
CREATE OR REPLACE VIEW v_officer_stats AS
SELECT 
    u.id,
    u.full_name,
    u.department,
    u.region,
    COUNT(DISTINCT ma.migrant_id) as total_migrants,
    SUM(CASE WHEN m.status = 'active' THEN 1 ELSE 0 END) as active_migrants,
    SUM(CASE WHEN m.departure_deadline < CURDATE() THEN 1 ELSE 0 END) as overstayed,
    COUNT(DISTINCT r.id) as total_reports,
    COUNT(DISTINCT CASE WHEN r.created_at >= DATE_SUB(CURDATE(), INTERVAL 7 DAY) THEN r.id END) as reports_this_week
FROM users u
LEFT JOIN migrant_assignments ma ON u.id = ma.user_id AND ma.is_active = TRUE
LEFT JOIN migrants m ON ma.migrant_id = m.id AND m.deleted_at IS NULL
LEFT JOIN reports r ON u.id = r.user_id
WHERE u.is_active = TRUE
GROUP BY u.id, u.full_name, u.department, u.region;

-- ================================================================
-- Хранимые процедуры
-- ================================================================

DELIMITER //

-- Процедура для создания уведомления
CREATE PROCEDURE sp_create_notification(
    IN p_user_id INT,
    IN p_migrant_id INT,
    IN p_title VARCHAR(200),
    IN p_message TEXT,
    IN p_priority VARCHAR(10),
    IN p_type VARCHAR(20)
)
BEGIN
    INSERT INTO notifications (user_id, migrant_id, title, message, priority, type)
    VALUES (p_user_id, p_migrant_id, p_title, p_message, p_priority, p_type);
    
    SELECT LAST_INSERT_ID() as notification_id;
END //

-- Процедура для отметки отработки
CREATE PROCEDURE sp_create_report(
    IN p_migrant_id INT,
    IN p_user_id INT,
    IN p_migrant_status VARCHAR(20),
    IN p_visit_date DATETIME,
    IN p_address_visited VARCHAR(255),
    IN p_lat DECIMAL(10,8),
    IN p_lng DECIMAL(11,8),
    IN p_comment TEXT,
    IN p_photos JSON
)
BEGIN
    DECLARE v_report_id INT;
    
    INSERT INTO reports (migrant_id, user_id, migrant_status, visit_date, 
                         address_visited, coordinates_lat, coordinates_lng, 
                         comment, photos)
    VALUES (p_migrant_id, p_user_id, p_migrant_status, p_visit_date,
            p_address_visited, p_lat, p_lng, p_comment, p_photos);
    
    SET v_report_id = LAST_INSERT_ID();
    
    -- Обновляем статус мигранта если нужно
    IF p_migrant_status = 'departed' THEN
        UPDATE migrants SET status = 'departed', status_reason = 'Покинул страну'
        WHERE id = p_migrant_id;
    END IF;
    
    IF p_migrant_status = 'detained' THEN
        UPDATE migrants SET status = 'detained', status_reason = 'Задержан'
        WHERE id = p_migrant_id;
    END IF;
    
    SELECT v_report_id as report_id;
END //

-- Процедура для ежедневной синхронизации
CREATE PROCEDURE sp_daily_sync_check()
BEGIN
    -- Создаём уведомления для мигрантов, у которых срок истекает через 3 дня
    INSERT INTO notifications (user_id, migrant_id, title, message, priority, type)
    SELECT 
        ma.user_id,
        m.id,
        'Срок выезда истекает',
        CONCAT('Мигрант ', m.full_name, ' должен покинуть страну через 3 дня'),
        'high',
        'departure_reminder'
    FROM migrants m
    INNER JOIN migrant_assignments ma ON m.id = ma.migrant_id AND ma.is_active = TRUE
    WHERE m.departure_deadline = DATE_ADD(CURDATE(), INTERVAL 3 DAY)
      AND m.status = 'active'
      AND m.deleted_at IS NULL
    ON DUPLICATE KEY UPDATE created_at = CURRENT_TIMESTAMP;
END //

DELIMITER ;

-- ================================================================
-- Триггеры
-- ================================================================

DELIMITER //

-- Триггер для логирования изменений в migrants
CREATE TRIGGER trg_migrants_audit_update
AFTER UPDATE ON migrants
FOR EACH ROW
BEGIN
    INSERT INTO audit_logs (action, entity_type, entity_id, old_values, new_values)
    VALUES ('UPDATE', 'migrant', OLD.id, 
            JSON_OBJECT('status', OLD.status, 'address', OLD.address),
            JSON_OBJECT('status', NEW.status, 'address', NEW.address));
END //

-- Триггер для создания уведомления при назначении мигранта
CREATE TRIGGER trg_assignment_create_notification
AFTER INSERT ON migrant_assignments
FOR EACH ROW
BEGIN
    DECLARE v_migrant_name VARCHAR(150);
    
    SELECT full_name INTO v_migrant_name FROM migrants WHERE id = NEW.migrant_id;
    
    INSERT INTO notifications (user_id, migrant_id, title, message, type, priority)
    VALUES (NEW.user_id, NEW.migrant_id, 
            'Новый мигрант назначен',
            CONCAT('Вам назначен мигрант: ', v_migrant_name),
            'assignment',
            'medium');
END //

DELIMITER ;

-- ================================================================
-- Конец схемы
-- ================================================================
