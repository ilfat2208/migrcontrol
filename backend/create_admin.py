"""
Скрипт для создания администратора
"""
import sys
import os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app.core.database import SessionLocal
from app.core.security import get_password_hash
from app.models.models import User

def create_admin():
    db = SessionLocal()
    
    # Проверяем, существует ли admin
    admin = db.query(User).filter(User.username == "admin").first()
    
    if admin:
        print("Пользователь 'admin' уже существует. Обновляю пароль...")
        admin.password_hash = get_password_hash("admin123")
        admin.is_active = True
        admin.is_admin = True
    else:
        print("Создаю пользователя 'admin'...")
        admin = User(
            username="admin",
            password_hash=get_password_hash("admin123"),
            full_name="Администратор Системы",
            employee_id="ADMIN001",
            department="МВД РК",
            region="Все регионы",
            is_admin=True,
            is_active=True,
        )
        db.add(admin)
    
    db.commit()
    print("✓ Пользователь 'admin' создан/обновлён")
    print("  Логин: admin")
    print("  Пароль: admin123")
    db.close()

if __name__ == "__main__":
    create_admin()
