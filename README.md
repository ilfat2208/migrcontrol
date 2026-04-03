# MigrControl - Мобильная система контроля мигрантов МВД РК

[![Flutter](https://img.shields.io/badge/Flutter-3.x-blue.svg)](https://flutter.dev)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.109-green.svg)](https://fastapi.tiangolo.com)
[![Python](https://img.shields.io/badge/Python-3.11-blue.svg)](https://python.org)
[![MySQL](https://img.shields.io/badge/MySQL-8.0-orange.svg)](https://mysql.com)

Мобильное приложение для участковых полицейских МВД Республики Казахстан с интеграцией миграционной базы данных.

## 📋 Содержание

- [Возможности](#возможности)
- [Архитектура](#архитектура)
- [Технологический стек](#технологический-стек)
- [Установка](#установка)
- [Запуск](#запуск)
- [API Документация](#api-документация)
- [Структура проекта](#структура-проекта)
- [Безопасность](#безопасность)

## 🎯 Возможности

### Для участковых полицейских:

- **📱 Главная панель**
  - Список уведомлений с цветовыми маркерами срочности
  - Статистика по мигрантам (всего, истекает, просрочено)
  - Быстрый доступ к основным функциям

- **🗺️ Карта**
  - Геолокация адресов мигрантов
  - Построение маршрутов патрулирования
  - Точки контроля на карте

- **📝 Отчёты (отработки)**
  - Фотофиксация с места посещения
  - Поле для комментариев
  - Статус «Отработано»
  - История отработок

- **🌐 Переводчик**
  - Текстовый перевод (RU ↔ EN/UZ/TJ/KY/KK)
  - Голосовой ввод и перевод
  - Шаблонные фразы для быстрой коммуникации

### Административные функции:

- Управление пользователями
- Синхронизация с миграционной БД МВД
- Push-уведомления участковым
- Статистика и отчётность

## 🏗️ Архитектура

```
┌─────────────────────────────────────────────────────────────┐
│                     MIGRCONTROL SYSTEM                       │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌──────────────┐      ┌──────────────┐      ┌───────────┐ │
│  │ Миграционная │─────▶│   Backend    │◀────▶│   MySQL   │ │
│  │  БД МВД РК   │      │  (FastAPI)   │      │  Database │ │
│  └──────────────┘      └──────┬───────┘      └───────────┘ │
│                               │                               │
│                               │ HTTPS                         │
│                               ▼                               │
│                    ┌──────────────────┐                       │
│                    │  Mobile App      │                       │
│                    │  (Flutter)       │                       │
│                    └──────────────────┘                       │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

## 🛠️ Технологический стек

### Backend
| Технология | Версия | Описание |
|------------|--------|----------|
| Python | 3.11+ | Язык программирования |
| FastAPI | 0.109+ | Веб-фреймворк |
| SQLAlchemy | 2.0+ | ORM |
| MySQL | 8.0+ | База данных |
| PyJWT | 2.8+ | JWT токены |
| Pydantic | 2.5+ | Валидация данных |

### Frontend (Mobile)
| Технология | Версия | Описание |
|------------|--------|----------|
| Flutter | 3.x | Кроссплатформенный фреймворк |
| Dart | 3.x | Язык программирования |
| Riverpod | 2.4+ | State management |
| GoRouter | 13.x | Маршрутизация |
| HTTP/Dio | - | Работа с API |

## 📦 Установка

### Требования

- Python 3.11 или выше
- MySQL 8.0 или выше
- Flutter 3.x
- Git

### Backend

```bash
cd backend

# Создание виртуального окружения
python -m venv venv
source venv/bin/activate  # Linux/Mac
# или
venv\Scripts\activate     # Windows

# Установка зависимостей
pip install -r requirements.txt

# Копирование .env файла
cp .env.example .env

# Редактирование .env (указать данные БД)
# DB_HOST=localhost
# DB_NAME=migrcontrol
# DB_USER=root
# DB_PASSWORD=your_password

# Создание базы данных
mysql -u root -p < database/schema.sql

# Запуск сервера разработки
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### Frontend (Mobile)

```bash
cd frontend

# Установка зависимостей
flutter pub get

# Запуск приложения
flutter run

# Сборка APK
flutter build apk --release

# Сборка iOS
flutter build ios
```

## 🚀 Запуск

### Backend

```bash
# Режим разработки
cd backend
uvicorn app.main:app --reload

# Продакшен режим
uvicorn app.main:app --host 0.0.0.0 --port 8000 --workers 4
```

API документация будет доступна по адресу:
- Swagger UI: http://localhost:8000/docs
- ReDoc: http://localhost:8000/redoc

### Frontend

```bash
# Режим разработки
cd frontend
flutter run

# Эмулятор Android
flutter emulators --launch <emulator_id>

# Устройство iOS
flutter run -d <device_id>
```

## 📚 API Документация

### Основные endpoints

#### Авторизация
```
POST /api/auth/login      - Вход
POST /api/auth/logout     - Выход
POST /api/auth/refresh    - Обновление токена
GET  /api/auth/me         - Информация о пользователе
```

#### Мигранты
```
GET  /api/migrants              - Список мигрантов
GET  /api/migrants/{id}         - Детали мигранта
POST /api/migrants              - Создание мигранта
PUT  /api/migrants/{id}         - Обновление мигранта
DELETE /api/migrants/{id}       - Удаление мигранта
GET  /api/migrants/expiring-soon - Истекающий срок
GET  /api/migrants/overstayed   - Просроченные
```

#### Уведомления
```
GET  /api/notifications              - Список уведомлений
GET  /api/notifications/unread-count - Количество непрочитанных
POST /api/notifications/mark-read    - Отметить прочитанными
POST /api/notifications/mark-all-read - Отметить все прочитанными
DELETE /api/notifications/{id}       - Удалить уведомление
```

#### Отчёты
```
GET  /api/reports        - Список отчётов
GET  /api/reports/{id}   - Детали отчёта
POST /api/reports        - Создание отчёта
PUT  /api/reports/{id}   - Обновление отчёта
DELETE /api/reports/{id} - Удаление отчёта
```

#### Переводчик
```
POST /api/translator/translate   - Текстовый перевод
GET  /api/translator/templates   - Шаблонные фразы
POST /api/translator/voice       - Голосовой перевод
```

### Пример запроса

```bash
# Вход
curl -X POST http://localhost:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username": "admin", "password": "password123"}'

# Получение списка мигрантов
curl -X GET http://localhost:8000/api/migrants \
  -H "Authorization: Bearer <token>"
```

## 📁 Структура проекта

```
migrcontrol/
├── backend/
│   ├── app/
│   │   ├── api/              # API endpoints
│   │   │   ├── auth.py
│   │   │   ├── migrants.py
│   │   │   ├── notifications.py
│   │   │   ├── reports.py
│   │   │   └── translator.py
│   │   ├── core/             # Конфигурация
│   │   │   ├── config.py
│   │   │   ├── database.py
│   │   │   └── security.py
│   │   ├── models/           # SQLAlchemy модели
│   │   │   └── models.py
│   │   ├── schemas/          # Pydantic схемы
│   │   │   └── schemas.py
│   │   └── main.py           # Главный файл
│   ├── database/
│   │   └── schema.sql        # Схема БД
│   └── requirements.txt
│
├── frontend/
│   ├── lib/
│   │   ├── config/           # Конфигурация
│   │   │   ├── routes.dart
│   │   │   └── theme.dart
│   │   ├── models/           # Модели данных
│   │   │   ├── user.dart
│   │   │   ├── migrant.dart
│   │   │   ├── notification.dart
│   │   │   └── report.dart
│   │   ├── providers/        # State management
│   │   │   ├── auth_provider.dart
│   │   │   ├── migrants_provider.dart
│   │   │   └── notifications_provider.dart
│   │   ├── screens/          # Экраны
│   │   │   ├── login/
│   │   │   ├── home/
│   │   │   ├── map/
│   │   │   ├── reports/
│   │   │   ├── translator/
│   │   │   └── ...
│   │   ├── services/         # Сервисы
│   │   │   └── api_service.dart
│   │   ├── widgets/          # Виджеты
│   │   │   ├── migrant_card.dart
│   │   │   └── ...
│   │   └── main.dart
│   └── pubspec.yaml
│
└── docs/
    └── ARCHITECTURE.md
```

## 🔒 Безопасность

### Меры защиты

1. **HTTPS/TLS** - Все соединения зашифрованы
2. **JWT Authentication** - Токены с ограниченным сроком действия
3. **Password Hashing** - bcrypt для хеширования паролей
4. **SQL Injection Protection** - ORM с параметризованными запросами
5. **Audit Logging** - Логирование всех действий
6. **Session Management** - Контроль активных сессий
7. **IP Whitelist** - Ограничение по IP (опционально)

### Роли пользователей

- **Участковый** - Доступ к назначенным мигрантам
- **Администратор** - Полный доступ ко всем функциям

## 📊 База данных

### Основные таблицы

| Таблица | Описание |
|---------|----------|
| users | Пользователи (участковые) |
| migrants | Мигранты |
| migrant_assignments | Назначения мигрантов участковым |
| notifications | Уведомления |
| reports | Отчёты (отработки) |
| translation_templates | Шаблоны переводов |
| translation_logs | История переводов |
| audit_logs | Аудит действий |
| user_sessions | Сессии пользователей |
| system_settings | Настройки системы |

## 🤝 Вклад

Этот проект создан для МВД Республики Казахстан.

## 📄 Лицензия

Внутренняя разработка МВД РК. Все права защищены.

## 📞 Контакты

По вопросам обращайтесь в Департамент миграционной службы МВД РК.

---

**Версия:** 1.0.0  
**Дата обновления:** Март 2026
