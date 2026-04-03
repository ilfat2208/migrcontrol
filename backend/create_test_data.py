"""
Скрипт для создания тестовых данных
"""
from sqlalchemy import create_engine, text
from datetime import datetime, timedelta
import os
from dotenv import load_dotenv

# Загрузка переменных окружения
load_dotenv()

# Подключение к базе данных
DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = os.getenv("DB_PORT", "3306")
DB_NAME = os.getenv("DB_NAME", "migrcontrol")
DB_USER = os.getenv("DB_USER", "root")
DB_PASSWORD = os.getenv("DB_PASSWORD", "root")

DATABASE_URL = f"mysql+pymysql://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}"

engine = create_engine(DATABASE_URL)

def create_test_data():
    with engine.connect() as conn:
        # Получаем первого пользователя
        result = conn.execute(text("SELECT id FROM users LIMIT 1"))
        user_row = result.first()
        
        if not user_row:
            print("❌ Пользователи не найдены! Создайте хотя бы одного пользователя.")
            return
        
        user_id = user_row[0]
        print(f"✓ Используем пользователя ID: {user_id}")
        
        # Получаем первого мигранта
        result = conn.execute(text("SELECT id FROM migrants WHERE deleted_at IS NULL LIMIT 1"))
        migrant_row = result.first()
        migrant_id = migrant_row[0] if migrant_row else None
        
        if migrant_id:
            print(f"✓ Используем мигранта ID: {migrant_id}")
        else:
            print("⚠ Мигранты не найдены, уведомления будут без привязки к мигранту")
        
        # Создаём тестовые уведомления
        test_notifications = [
            {
                'user_id': user_id,
                'migrant_id': migrant_id,
                'title': 'Истекает виза',
                'message': 'У мигранта Иванова А.А. истекает виза через 3 дня. Необходимо принять меры.',
                'priority': 'high',
                'type': 'visa_expiry',
                'is_read': False,
                'created_at': datetime.utcnow() - timedelta(hours=2)
            },
            {
                'user_id': user_id,
                'migrant_id': migrant_id,
                'title': 'Напоминание об отчёте',
                'message': 'Не забудьте сдать ежемесячный отчёт до конца недели.',
                'priority': 'medium',
                'type': 'report_required',
                'is_read': False,
                'created_at': datetime.utcnow() - timedelta(hours=5)
            },
            {
                'user_id': user_id,
                'migrant_id': None,
                'title': 'Новое задание',
                'message': 'Вам назначено новое задание на проверку адреса.',
                'priority': 'medium',
                'type': 'assignment',
                'is_read': False,
                'created_at': datetime.utcnow() - timedelta(days=1)
            },
            {
                'user_id': user_id,
                'migrant_id': migrant_id,
                'title': 'Выезд из РК',
                'message': 'Мигрант Петров Б.Б. покинул территорию РК.',
                'priority': 'low',
                'type': 'departure_reminder',
                'is_read': True,
                'created_at': datetime.utcnow() - timedelta(days=2)
            },
            {
                'user_id': user_id,
                'migrant_id': None,
                'title': 'Обновление системы',
                'message': 'Система обновлена до версии 1.1.0. Добавлены новые функции.',
                'priority': 'low',
                'type': 'system',
                'is_read': False,
                'created_at': datetime.utcnow() - timedelta(days=3)
            },
        ]
        
        # Вставляем уведомления
        for notif in test_notifications:
            conn.execute(text("""
                INSERT INTO notifications 
                (user_id, migrant_id, title, message, priority, type, is_read, created_at)
                VALUES 
                (:user_id, :migrant_id, :title, :message, :priority, :type, :is_read, :created_at)
            """), notif)
        
        conn.commit()
        
        print(f"\n✓ Создано {len(test_notifications)} тестовых уведомлений")
        print("✓ Теперь перезапустите приложение и проверьте уведомления")

if __name__ == "__main__":
    print("🚀 Создание тестовых уведомлений...\n")
    create_test_data()
