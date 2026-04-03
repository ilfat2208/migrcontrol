# 📖 Инструкция по запуску MigrControl

## Требования

### Для Backend:
- Python 3.11 или выше
- MySQL 8.0 или выше
- pip (менеджер пакетов Python)

### Для Frontend:
- Flutter 3.x
- Dart 3.x
- Android Studio / VS Code
- Эмулятор Android или устройство iOS

---

## 📌 Шаг 1: Установка и настройка Backend

### 1.1 Перейдите в директорию backend
```bash
cd d:\migrcontrol\backend
```

### 1.2 Создайте виртуальное окружение
```bash
python -m venv venv
```

### 1.3 Активируйте виртуальное окружение
```bash
# Windows
venv\Scripts\activate

# Linux/Mac
source venv/bin/activate
```

### 1.4 Установите зависимости
```bash
pip install -r requirements.txt
```

### 1.5 Создайте файл конфигурации .env
```bash
# Скопируйте пример
copy .env.example .env
```

### 1.6 Отредактируйте файл .env
Откройте файл `d:\migrcontrol\backend\.env` и укажите ваши данные:

```env
# Database
DB_HOST=localhost
DB_PORT=3306
DB_NAME=migrcontrol
DB_USER=root
DB_PASSWORD=ваш_пароль_mysql

# Security (обязательно измените!)
SECRET_KEY=ваш-секретный-ключ-минимум-32-символа
```

### 1.7 Создайте базу данных MySQL

#### Вариант А: Через командную строку MySQL
```bash
mysql -u root -p < database/schema.sql
```

#### Вариант Б: Через MySQL Workbench или phpMyAdmin
1. Откройте MySQL Workbench / phpMyAdmin
2. Выполните SQL-скрипт из файла `d:\migrcontrol\backend\database\schema.sql`

#### Вариант В: Вручную через MySQL CLI
```bash
mysql -u root -p
```

```sql
CREATE DATABASE migrcontrol CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE migrcontrol;
SOURCE d:/migrcontrol/backend/database/schema.sql;
EXIT;
```

### 1.8 Проверьте подключение к БД
Убедитесь, что MySQL сервер запущен и данные из `.env` верны.

### 1.9 Запустите Backend сервер
```bash
# Режим разработки (с автоперезагрузкой)
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

# Продакшен режим
uvicorn app.main:app --host 0.0.0.0 --port 8000 --workers 4
```

### 1.10 Проверьте работу API
Откройте в браузере:
- **Главная страница:** http://localhost:8000
- **Swagger документация:** http://localhost:8000/docs
- **ReDoc документация:** http://localhost:8000/redoc
- **Проверка здоровья:** http://localhost:8000/health

Вы должны увидеть информацию о приложении.

---

## 📌 Шаг 2: Создание первого пользователя

### Через API (рекомендуется)

Откройте http://localhost:8000/docs и выполните запрос:

**POST** `/api/auth/register`

```json
{
  "username": "admin",
  "password": "admin123",
  "full_name": "Администратор Системы",
  "employee_id": "000001",
  "department": "Департамент миграционной службы",
  "region": "Алматы",
  "phone": "+77010000000",
  "email": "admin@mvd.kz"
}
```

### Или через SQL
```sql
USE migrcontrol;

INSERT INTO users (username, password_hash, full_name, employee_id, department, region, phone, email, is_admin, is_active)
VALUES (
  'admin',
  '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYzS3MebAJu',
  'Администратор Системы',
  '000001',
  'Департамент миграционной службы',
  'Алматы',
  '+77010000000',
  'admin@mvd.kz',
  TRUE,
  TRUE
);
```

**Пароль по умолчанию:** `admin123`

---

## 📌 Шаг 3: Установка и настройка Frontend

### 3.1 Перейдите в директорию frontend
```bash
cd d:\migrcontrol\frontend
```

### 3.2 Установите зависимости Flutter
```bash
flutter pub get
```

### 3.3 Проверьте установку Flutter
```bash
flutter doctor
```

Устраните все проблемы, если они обнаружены.

### 3.4 Настройте подключение к API

Откройте файл `d:\migrcontrol\frontend\lib\services\api_service.dart`

Найдите строку:
```dart
static const String _baseUrl = 'http://192.168.1.100:8000/api';
```

Замените на ваш адрес:
```dart
// Для эмулятора Android
static const String _baseUrl = 'http://10.0.2.2:8000/api';

// Для iOS симулятора
static const String _baseUrl = 'http://localhost:8000/api';

// Для физического устройства (укажите IP вашего компьютера)
static const String _baseUrl = 'http://192.168.1.XXX:8000/api';
```

### 3.5 Запустите приложение

#### Запуск на эмуляторе Android
```bash
# Запустить доступный эмулятор
flutter emulators

# Запуск конкретного эмулятора
flutter emulators --launch <emulator_id>

# Запуск приложения
flutter run
```

#### Запуск на iOS симуляторе
```bash
# Запуск на iOS симуляторе
flutter run -d ios

# Выбор устройства
flutter devices
flutter run -d <device_id>
```

#### Запуск на физическом устройстве
1. Включите отладку по USB на устройстве
2. Подключите устройство к компьютеру
3. Выполните:
```bash
flutter run
```

---

## 📌 Шаг 4: Проверка работы приложения

### 4.1 Вход в систему

1. Запустите приложение
2. Введите данные:
   - **Имя пользователя:** `admin`
   - **Пароль:** `admin123`
3. Нажмите "Войти"

### 4.2 Проверка основного функционала

- ✅ **Главная:** Должна отображаться статистика и список мигрантов
- ✅ **Уведомления:** Должен работать экран уведомлений
- ✅ **Переводчик:** Должен работать текстовый перевод
- ✅ **Профиль:** Должна отображаться информация о пользователе

---

## 🔧 Решение проблем

### Backend не запускается

**Ошибка: ModuleNotFoundError**
```bash
pip install -r requirements.txt
```

**Ошибка: Can't connect to MySQL server**
1. Проверьте, запущен ли MySQL:
```bash
# Windows
net start MySQL80

# Linux
sudo systemctl status mysql
```

2. Проверьте данные в `.env`

**Ошибка: Table doesn't exist**
```bash
mysql -u root -p < database/schema.sql
```

### Frontend не запускается

**Ошибка: Pub get failed**
```bash
flutter clean
flutter pub get
```

**Ошибка: No devices found**
- Для Android: запустите эмулятор через Android Studio
- Для iOS: откройте Xcode и запустите симулятор

**Ошибка: Unable to connect to API**
1. Проверьте, запущен ли backend
2. Проверьте URL в `api_service.dart`
3. Для Android эмулятора используйте `10.0.2.2` вместо `localhost`

### Проблемы с базой данных

**Сброс базы данных:**
```sql
DROP DATABASE IF EXISTS migrcontrol;
CREATE DATABASE migrcontrol CHARACTER SET utf8mb4;
USE migrcontrol;
SOURCE d:/migrcontrol/backend/database/schema.sql;
```

---

## 📊 Тестовые данные

### Добавить тестовых мигрантов

```sql
USE migrcontrol;

INSERT INTO migrants (full_name, nationality, passport_number, visa_expiry_date, departure_deadline, status, address, city, region, latitude, longitude) VALUES
('Иванов Иван Иванович', 'Россия', 'RF1234567', '2026-06-01', '2026-04-05', 'active', 'ул. Абая 10, кв. 25', 'Алматы', 'Алматы', 43.2389, 76.9458),
('Петров Петр Петрович', 'Узбекистан', 'UZ9876543', '2026-05-15', '2026-04-02', 'active', 'пр. Достык 50, кв. 10', 'Алматы', 'Алматы', 43.2508, 76.9530),
('Ли Дмитрий', 'Корея', 'KR5555555', '2026-03-25', '2026-03-28', 'active', 'ул. Толе би 100', 'Алматы', 'Алматы', 43.2476, 76.9312),
('Алиев Али Алиевич', 'Таджикистан', 'TJ1111111', '2026-02-01', '2026-02-05', 'overstayed', 'ул. Сатпаева 20', 'Алматы', 'Алматы', 43.2352, 76.8928),
('Ким Анна', 'Казахстан', 'KZ7777777', '2026-12-31', '2027-01-10', 'departed', 'ул. Желтоксан 75', 'Алматы', 'Алматы', 43.2297, 76.8964);

-- Назначить мигрантов администратору
INSERT INTO migrant_assignments (migrant_id, user_id, assigned_by)
SELECT id, 1, 1 FROM users WHERE username = 'admin';
```

### Добавить тестовые уведомления

```sql
INSERT INTO notifications (user_id, migrant_id, title, message, priority, type) VALUES
(1, 1, 'Срок выезда истекает', 'Мигрант Иванов И.И. должен покинуть страну через 3 дня', 'high', 'departure_reminder'),
(1, 2, 'Напоминание о визе', 'Виза мигранта Петров П.П. истекает через 2 недели', 'medium', 'visa_expiry'),
(1, NULL, 'Ежедневный отчёт', 'Не забудьте сдать ежедневный отчёт до 18:00', 'low', 'system');
```

---

## 🎯 Быстрый старт (все команды подряд)

### Backend
```bash
cd d:\migrcontrol\backend
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
# Отредактируйте .env (укажите пароль MySQL)
mysql -u root -p < database\schema.sql
uvicorn app.main:app --reload
```

### Frontend (в новом терминале)
```bash
cd d:\migrcontrol\frontend
flutter pub get
flutter run
```

---

## 📞 Поддержка

При возникновении проблем:

1. Проверьте логи backend в консоли
2. Проверьте логи Flutter в консоли (`flutter logs`)
3. Убедитесь, что все службы запущены
4. Проверьте сетевое подключение

---

**Версия инструкции:** 1.0  
**Дата:** Март 2026
