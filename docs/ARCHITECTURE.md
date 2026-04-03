# Архитектура системы MigrControl

## Общая схема

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         MIGRCONTROL SYSTEM                              │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                         │
│  ┌──────────────────┐         ┌─────────────────────────────────────┐  │
│  │  Миграционная    │         │         MigrControl Backend         │  │
│  │  БД МВД РК       │────────▶│         (FastAPI + MySQL)           │  │
│  │  (внешняя)       │         │                                     │  │
│  └──────────────────┘         │  ┌───────────────────────────────┐  │  │
│         │                     │  │     API Endpoints             │  │  │
│         │ HTTPS               │  │  - /auth/*                    │  │  │
│         │ ежедневно           │  │  - /migrants/*                │  │  │
│         ▼                     │  │  - /notifications/*           │  │  │
│  ┌──────────────────┐         │  │  - /reports/*                 │  │  │
│  │  Middleware /    │────────▶│  │  - /translator/*              │  │  │
│  │  Push-сервер     │         │  └───────────────────────────────┘  │  │
│  └──────────────────┘         │                                     │  │
│                               │  ┌───────────────────────────────┐  │  │
│                               │  │     Services                  │  │  │
│                               │  │  - AuthService                │  │  │
│                               │  │  - MigrantService             │  │  │
│                               │  │  - NotificationService        │  │  │
│                               │  │  - ReportService              │  │  │
│                               │  │  - TranslationService         │  │  │
│                               │  └───────────────────────────────┘  │  │
│                               │                                     │  │
│                               │  ┌───────────────────────────────┐  │  │
│                               │  │     MySQL Database            │  │  │
│                               │  │  - users                      │  │  │
│                               │  │  - migrants                   │  │  │
│                               │  │  - notifications              │  │  │
│                               │  │  - reports                    │  │  │
│                               │  │  - translation_logs           │  │  │
│                               │  └───────────────────────────────┘  │  │
│                               └─────────────────────────────────────┘  │
│                                          ▲                              │
│                                          │ HTTPS + Token Auth           │
│                                          │                              │
│                               ┌─────────────────────────────────────┐  │
│                               │    Mobile App (Flutter)             │  │
│                               │                                     │  │
│                               │  ┌─────────┐ ┌─────────┐ ┌───────┐  │  │
│                               │  │ Главная │ │  Карта  │ │Отчёты │  │  │
│                               │  └─────────┘ └─────────┘ └───────┘  │  │
│                               │  ┌─────────────────────────────┐    │  │
│                               │  │      Переводчик             │    │  │
│                               │  └─────────────────────────────┘    │  │
│                               └─────────────────────────────────────┘  │
│                                                                         │
└─────────────────────────────────────────────────────────────────────────┘
```

## Компоненты системы

### 1. Backend (FastAPI + MySQL)

**Структура:**
```
backend/
├── app/
│   ├── api/              # API роуты
│   │   ├── auth.py       # Авторизация
│   │   ├── migrants.py   # Работа с мигрантами
│   │   ├── notifications.py  # Уведомления
│   │   ├── reports.py    # Отчёты
│   │   └── translator.py # Переводчик
│   ├── core/             # Ядро
│   │   ├── config.py     # Конфигурация
│   │   ├── security.py   # Безопасность
│   │   └── database.py   # Подключение к БД
│   ├── models/           # SQLAlchemy модели
│   ├── schemas/          # Pydantic схемы
│   ├── services/         # Бизнес-логика
│   └── utils/            # Утилиты
├── migrations/           # Миграции БД
├── tests/                # Тесты
└── requirements.txt      # Зависимости
```

**API Endpoints:**

| Endpoint | Метод | Описание |
|----------|-------|----------|
| `/api/auth/login` | POST | Вход по токену |
| `/api/auth/logout` | POST | Выход |
| `/api/migrants/list` | GET | Список мигрантов |
| `/api/migrants/{id}` | GET | Детали мигранта |
| `/api/migrants/{id}/location` | GET | Геолокация |
| `/api/notifications/list` | GET | Список уведомлений |
| `/api/notifications/mark-read` | POST | Отметка прочитанным |
| `/api/reports/create` | POST | Создание отчёта |
| `/api/reports/{id}` | GET | Получение отчёта |
| `/api/translator/text` | POST | Текстовый перевод |
| `/api/translator/voice` | POST | Голосовой перевод |
| `/api/translator/templates` | GET | Шаблонные фразы |

### 2. Мобильное приложение (Flutter)

**Структура:**
```
frontend/
├── lib/
│   ├── main.dart           # Точка входа
│   ├── app.dart            # Настройки приложения
│   ├── config/             # Конфигурация
│   │   ├── routes.dart     # Маршруты
│   │   └── constants.dart  # Константы
│   ├── models/             # Модели данных
│   │   ├── migrant.dart
│   │   ├── notification.dart
│   │   └── report.dart
│   ├── services/           # Сервисы
│   │   ├── api_service.dart
│   │   ├── auth_service.dart
│   │   └── notification_service.dart
│   ├── providers/          # State management
│   │   ├── auth_provider.dart
│   │   └── migrant_provider.dart
│   ├── screens/            # Экраны
│   │   ├── login/          # Вход
│   │   ├── home/           # Главная
│   │   ├── map/            # Карта
│   │   ├── reports/        # Отчёты
│   │   └── translator/     # Переводчик
│   └── widgets/            # Виджеты
│       ├── migrant_card.dart
│       ├── notification_tile.dart
│       └── report_form.dart
├── assets/                 # Ресурсы
│   ├── images/
│   └── translations/
└── test/                   # Тесты
```

**Экраны приложения:**

1. **Login Screen** - Авторизация участкового
2. **Home Screen** - Список уведомлений с цветовой маркировкой
3. **Map Screen** - Карта с точками контроля, построение маршрута
4. **Report Screen** - Создание отчёта с фотофиксацией
5. **Translator Screen** - Переводчик (текст/голос/шаблоны)

### 3. База данных (MySQL)

**Сущности:**

```
┌─────────────────┐       ┌─────────────────┐
│     users       │       │    migrants     │
├─────────────────┤       ├─────────────────┤
│ id (PK)         │       │ id (PK)         │
│ username        │       │ full_name       │
│ password_hash   │       │ nationality     │
│ token           │       │ passport_number │
│ department      │       │ visa_type       │
│ is_active       │       │ expiry_date     │
│ created_at      │       │ address         │
└─────────────────┘       │ latitude        │
         │                │ longitude       │
         │                │ status          │
         │                │ created_at      │
         │                └─────────────────┘
         │                         │
         │                ┌─────────────────┐
         │                │  notifications  │
         │                ├─────────────────┤
         │                │ id (PK)         │
         │◀───────────────│ migrant_id (FK) │
         │                │ user_id (FK)    │
         │                │ message         │
         │                │ priority        │
         │                │ is_read         │
         │                │ created_at      │
         │                └─────────────────┘
         │
         │       ┌─────────────────┐
         └──────▶│     reports     │
                 ├─────────────────┤
                 │ id (PK)         │
                 │ migrant_id (FK) │
                 │ user_id (FK)    │
                 │ photo_path      │
                 │ comment         │
                 │ status          │
                 │ created_at      │
                 └─────────────────┘
```

## Безопасность

### Меры защиты:

1. **HTTPS** - Все API запросы только по HTTPS
2. **Token Auth** - JWT токены с ограниченным сроком действия
3. **IP Whitelist** - Ограничение по IP-адресам
4. **Шифрование** - AES-256 для локального хранения данных
5. **Логирование** - Все действия записываются в audit log
6. **Session Management** - Контроль активных сессий

### Схема аутентификации:

```
┌─────────────┐      ┌──────────────┐      ┌─────────────┐
│   App       │      │   Backend    │      │    MySQL    │
└──────┬──────┘      └──────┬───────┘      └──────┬──────┘
       │                    │                      │
       │  POST /auth/login  │                      │
       │───────────────────▶│                      │
       │                    │  Проверка credentials │
       │                    │─────────────────────▶│
       │                    │                      │
       │                    │  Возврат данных      │
       │                    │◀─────────────────────│
       │                    │                      │
       │                    │  Генерация JWT       │
       │  JWT Token         │                      │
       │◀───────────────────│                      │
       │                    │                      │
       │  Запросы с токеном │                      │
       │───────────────────▶│                      │
       │                    │  Валидация токена    │
       │                    │                      │
```

## Интеграция с миграционной БД МВД

### Процесс синхронизации:

```
┌──────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│  Миграционная    │    │   Middleware    │    │  MigrControl    │
│  БД МВД          │    │   (Scheduler)   │    │  Backend        │
└────────┬─────────┘    └────────┬────────┘    └────────┬────────┘
         │                       │                       │
         │  Ежедневный запрос    │                       │
         │◀──────────────────────│                       │
         │                       │                       │
         │  Выгрузка данных      │                       │
         │──────────────────────▶│                       │
         │                       │                       │
         │                       │  Обработка данных     │
         │                       │  (фильтрация,         │
         │                       │   нормализация)       │
         │                       │                       │
         │                       │  POST /api/sync       │
         │                       │──────────────────────▶│
         │                       │                       │
         │                       │                       │  Сохранение
         │                       │                       │  в БД
         │                       │  Response             │
         │                       │◀──────────────────────│
         │                       │                       │
         │                       │  Push-уведомления     │
         │                       │  участникам           │
```

## Push-уведомления

### Типы уведомлений:

| Приоритет | Цвет | Описание |
|-----------|------|----------|
| HIGH | 🔴 Красный | Выезд в течение 24 часов |
| MEDIUM | 🟡 Жёлтый | Выезд в течение 2-3 дней |
| LOW | 🟢 Зелёный | Выезд в течение 4-5 дней |

### Процесс отправки:

```
Backend → Firebase Cloud Messaging → Flutter App
         (FCM Push Server)
```

## Масштабируемость

### Горизонтальное масштабирование:

```
              ┌─────────────┐
              │   Nginx     │
              │  (Load      │
              │   Balancer) │
              └──────┬──────┘
                     │
        ┌────────────┼────────────┐
        │            │            │
┌───────▼───┐ ┌──────▼────┐ ┌────▼────────┐
│ Backend 1 │ │ Backend 2 │ │ Backend N   │
└───────┬───┘ └──────┬─────┘ └────┬────────┘
        │            │             │
        └────────────┼─────────────┘
                     │
              ┌──────▼──────┐
              │   MySQL     │
              │   Cluster   │
              └─────────────┘
```
cd d:\migrcontrol\backend
.\venv\Scripts\activate
uvicorn app.main:app --reload

Или используйте полный путь:

.\venv\Scripts\uvicorn.exe app.main:app --reload
Полная команда:

cd d:\migrcontrol\backend
.\venv\Scripts\activate
uvicorn app.main:app --reload

# Frontend (в другом терминале)
flutter run -d windows