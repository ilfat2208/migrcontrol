"""
Админ-панель для MigrControl
Основано на SQLAdmin
"""
from fastapi import FastAPI
from sqladmin import Admin, ModelView
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.core.config import settings
from app.models.models import User, Migrant, Report, Notification, MigrantAssignment

# === НАСТРОЙКИ ===
DATABASE_URL = settings.DATABASE_URL

# Создание движка и сессии
engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(bind=engine)

# Создание FastAPI приложения для админки
app = FastAPI(
    title="MigrControl Admin",
    description="Панель администратора для управления данными",
    version="1.0.0"
)

# Создание админ-панели
admin = Admin(
    app, 
    engine,
    title="MigrControl Admin",
    logo_url="https://cdn-icons-png.flaticon.com/512/2921/2921226.png",
)


# === АДМИНКА ДЛЯ ПОЛЬЗОВАТЕЛЕЙ ===
class UserAdmin(ModelView, model=User):
    column_list = [
        User.id, 
        User.username, 
        User.full_name, 
        User.employee_id,
        User.department,
        User.region,
        User.is_admin,
        User.is_active,
        User.created_at
    ]
    column_searchable_list = [User.username, User.full_name, User.employee_id]
    column_filters = [User.is_admin, User.is_active, User.region]
    column_default_sort = [(User.created_at, True)]
    column_editable_list = [User.is_admin, User.is_active]
    form_columns = [
        User.username,
        User.full_name,
        User.employee_id,
        User.department,
        User.region,
        User.phone,
        User.email,
        User.is_admin,
        User.is_active,
    ]
    column_labels = {
        User.username: "Логин",
        User.full_name: "ФИО",
        User.employee_id: "Табельный номер",
        User.department: "Подразделение",
        User.region: "Регион",
        User.is_admin: "Администратор",
        User.is_active: "Активен",
        User.created_at: "Дата создания",
    }
    name = "Пользователи"
    name_plural = "Пользователи"


# === АДМИНКА ДЛЯ МИГРАНТОВ ===
class MigrantAdmin(ModelView, model=Migrant):
    column_list = [
        Migrant.id,
        Migrant.full_name,
        Migrant.nationality,
        Migrant.passport_number,
        Migrant.status,
        Migrant.city,
        Migrant.visa_expiry_date,
        Migrant.departure_deadline,
    ]
    column_searchable_list = [
        Migrant.full_name, 
        Migrant.passport_number, 
        Migrant.phone
    ]
    column_filters = [
        Migrant.status, 
        Migrant.nationality, 
        Migrant.region,
        Migrant.city
    ]
    column_default_sort = [(Migrant.created_at, True)]
    form_columns = [
        Migrant.full_name,
        Migrant.nationality,
        Migrant.passport_number,
        Migrant.passport_country,
        Migrant.birth_date,
        Migrant.gender,
        Migrant.visa_type,
        Migrant.visa_number,
        Migrant.visa_issue_date,
        Migrant.visa_expiry_date,
        Migrant.departure_deadline,
        Migrant.status,
        Migrant.status_reason,
        Migrant.address,
        Migrant.city,
        Migrant.region,
        Migrant.latitude,
        Migrant.longitude,
        Migrant.phone,
        Migrant.email,
        Migrant.notes,
    ]
    column_labels = {
        Migrant.full_name: "ФИО",
        Migrant.nationality: "Гражданство",
        Migrant.passport_number: "Паспорт",
        Migrant.status: "Статус",
        Migrant.city: "Город",
        Migrant.region: "Регион",
        Migrant.visa_expiry_date: "Истекает виза",
        Migrant.departure_deadline: "Дедлайн выезда",
        Migrant.latitude: "Широта",
        Migrant.longitude: "Долгота",
    }
    name = "Мигрант"
    name_plural = "Мигранты"


# === АДМИНКА ДЛЯ ОТЧЁТОВ ===
class ReportAdmin(ModelView, model=Report):
    column_list = [
        Report.id,
        Report.migrant_id,
        Report.user_id,
        Report.migrant_status,
        Report.visit_date,
        Report.address_visited,
        Report.is_verified,
        Report.created_at,
    ]
    column_filters = [
        Report.migrant_status,
        Report.is_verified,
    ]
    column_default_sort = [(Report.visit_date, True)]
    column_editable_list = [Report.is_verified]
    column_labels = {
        Report.migrant_id: "Мигрант",
        Report.user_id: "Сотрудник",
        Report.migrant_status: "Статус",
        Report.visit_date: "Дата визита",
        Report.address_visited: "Адрес",
        Report.is_verified: "Проверен",
        Report.created_at: "Дата создания",
    }
    name = "Отчёт"
    name_plural = "Отчёты"


# === АДМИНКА ДЛЯ УВЕДОМЛЕНИЙ ===
class NotificationAdmin(ModelView, model=Notification):
    column_list = [
        Notification.id,
        Notification.user_id,
        Notification.title,
        Notification.priority,
        Notification.type,
        Notification.is_read,
        Notification.created_at,
    ]
    column_filters = [
        Notification.priority,
        Notification.type,
        Notification.is_read,
    ]
    column_default_sort = [(Notification.created_at, True)]
    column_editable_list = [Notification.is_read]
    column_labels = {
        Notification.user_id: "Пользователь",
        Notification.title: "Заголовок",
        Notification.priority: "Приоритет",
        Notification.type: "Тип",
        Notification.is_read: "Прочитано",
        Notification.created_at: "Дата создания",
    }
    name = "Уведомление"
    name_plural = "Уведомления"


# === АДМИНКА ДЛЯ НАЗНАЧЕНИЙ ===
class MigrantAssignmentAdmin(ModelView, model=MigrantAssignment):
    column_list = [
        MigrantAssignment.id,
        MigrantAssignment.migrant_id,
        MigrantAssignment.user_id,
        MigrantAssignment.is_active,
        MigrantAssignment.assigned_at,
    ]
    column_filters = [MigrantAssignment.is_active]
    column_labels = {
        MigrantAssignment.migrant_id: "Мигрант",
        MigrantAssignment.user_id: "Сотрудник",
        MigrantAssignment.is_active: "Активно",
        MigrantAssignment.assigned_at: "Дата назначения",
    }
    name = "Назначение"
    name_plural = "Назначения"


# === РЕГИСТРАЦИЯ ВСЕХ ВИДОВ ===
admin.add_view(UserAdmin)
admin.add_view(MigrantAdmin)
admin.add_view(ReportAdmin)
admin.add_view(NotificationAdmin)
admin.add_view(MigrantAssignmentAdmin)


# === КОРНЕВОЙ МАРШРУТ ===
@app.get("/")
async def admin_root():
    return {"message": "MigrControl Admin Panel", "admin_url": "/admin"}


if __name__ == "__main__":
    import uvicorn
    # Запуск админки на порту 8001
    uvicorn.run(
        "admin:app",
        host="0.0.0.0",
        port=8001,
        reload=settings.DEBUG
    )
