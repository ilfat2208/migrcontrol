"""
Админ-панель для MigrControl - Минимальная версия
"""
from fastapi import FastAPI
from sqladmin import Admin, ModelView
from sqlalchemy import create_engine

from app.core.config import settings
from app.models.models import User, Migrant, Report, Notification

# === НАСТРОЙКИ ===
DATABASE_URL = settings.DATABASE_URL

# Создание движка
engine = create_engine(DATABASE_URL)

# Создание FastAPI приложения для админки
app = FastAPI(
    title="MigrControl Admin",
)

# Создание админ-панели
admin = Admin(
    app, 
    engine,
    title="MigrControl Admin",
)


# === ПРОСТАЯ АДМИНКА ДЛЯ ПОЛЬЗОВАТЕЛЕЙ ===
class UserAdmin(ModelView, model=User):
    column_list = [User.id, User.username, User.full_name, User.is_admin, User.is_active]
    column_searchable_list = [User.username, User.full_name]
    column_filters = [User.is_admin, User.is_active]
    name = "Пользователи"
    name_plural = "Пользователи"


# === ПРОСТАЯ АДМИНКА ДЛЯ МИГРАНТОВ ===
class MigrantAdmin(ModelView, model=Migrant):
    column_list = [
        Migrant.id, 
        Migrant.full_name, 
        Migrant.passport_number,
        Migrant.status,
        Migrant.latitude,
        Migrant.longitude,
    ]
    column_searchable_list = [Migrant.full_name, Migrant.passport_number]
    column_filters = [Migrant.status]
    column_labels = {
        Migrant.latitude: "Широта",
        Migrant.longitude: "Долгота",
    }
    name = "Мигрант"
    name_plural = "Мигранты"


# === ПРОСТАЯ АДМИНКА ДЛЯ ОТЧЁТОВ ===
class ReportAdmin(ModelView, model=Report):
    column_list = [
        Report.id,
        Report.migrant_id,
        Report.migrant_status,
        Report.visit_date,
        Report.created_at,
    ]
    column_filters = [Report.migrant_status]
    name = "Отчёт"
    name_plural = "Отчёты"


# === ПРОСТАЯ АДМИНКА ДЛЯ УВЕДОМЛЕНИЙ ===
class NotificationAdmin(ModelView, model=Notification):
    column_list = [
        Notification.id,
        Notification.title,
        Notification.priority,
        Notification.is_read,
        Notification.created_at,
    ]
    column_filters = [Notification.priority, Notification.is_read]
    name = "Уведомление"
    name_plural = "Уведомления"


# === РЕГИСТРАЦИЯ ВСЕХ ВИДОВ ===
admin.add_view(UserAdmin)
admin.add_view(MigrantAdmin)
admin.add_view(ReportAdmin)
admin.add_view(NotificationAdmin)


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(
        "admin:app",
        host="0.0.0.0",
        port=8001,
        reload=False
    )
