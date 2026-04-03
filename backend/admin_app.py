"""
Админ-панель для MigrControl на FastAPI + Jinja2
"""
from fastapi import FastAPI, Request, Depends, Form, HTTPException
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates
from fastapi.staticfiles import StaticFiles
from sqlalchemy.orm import Session
from typing import Optional, List
import os

from app.core.database import get_db
from app.models.models import User, Migrant, Report, Notification

# Создание приложения
app = FastAPI(title="MigrControl Admin")

# Шаблоны
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
templates = Jinja2Templates(directory=os.path.join(BASE_DIR, "admin_templates"))

# === ГЛАВНАЯ СТРАНИЦА ===
@app.get("/", response_class=HTMLResponse)
async def admin_dashboard(request: Request, db: Session = Depends(get_db)):
    """Главная панель администратора"""
    # Статистика
    users_count = db.query(User).count()
    migrants_count = db.query(Migrant).filter(Migrant.deleted_at.is_(None)).count()
    reports_count = db.query(Report).count()
    unread_notifications = db.query(Notification).filter(Notification.is_read == False).count()
    
    return templates.TemplateResponse("dashboard.html", {
        "request": request,
        "users_count": users_count,
        "migrants_count": migrants_count,
        "reports_count": reports_count,
        "unread_notifications": unread_notifications,
    })


# === ПОЛЬЗОВАТЕЛИ ===
@app.get("/users", response_class=HTMLResponse)
async def users_list(request: Request, db: Session = Depends(get_db)):
    """Список пользователей"""
    users = db.query(User).all()
    return templates.TemplateResponse("users/list.html", {
        "request": request,
        "users": users,
    })


@app.get("/users/create", response_class=HTMLResponse)
async def user_create_form(request: Request):
    """Форма создания пользователя"""
    return templates.TemplateResponse("users/form.html", {
        "request": request,
        "user": None,
        "action": "create",
    })


@app.post("/users/create")
async def user_create(
    request: Request,
    username: str = Form(...),
    full_name: str = Form(...),
    employee_id: str = Form(...),
    department: str = Form(...),
    region: str = Form(...),
    phone: str = Form(None),
    email: str = Form(None),
    password: str = Form(...),
    is_admin: bool = Form(False),
    is_active: bool = Form(True),
    db: Session = Depends(get_db)
):
    """Создание пользователя"""
    from app.core.security import get_password_hash
    
    user = User(
        username=username,
        full_name=full_name,
        employee_id=employee_id,
        department=department,
        region=region,
        phone=phone,
        email=email,
        password_hash=get_password_hash(password),
        is_admin=is_admin,
        is_active=is_active,
    )
    db.add(user)
    db.commit()
    
    return RedirectResponse(url="/users", status_code=303)


@app.get("/users/{user_id}/edit", response_class=HTMLResponse)
async def user_edit_form(request: Request, user_id: int, db: Session = Depends(get_db)):
    """Форма редактирования пользователя"""
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")
    
    return templates.TemplateResponse("users/form.html", {
        "request": request,
        "user": user,
        "action": "edit",
    })


@app.post("/users/{user_id}/edit")
async def user_edit(
    request: Request,
    user_id: int,
    full_name: str = Form(...),
    employee_id: str = Form(...),
    department: str = Form(...),
    region: str = Form(...),
    phone: str = Form(None),
    email: str = Form(None),
    is_admin: bool = Form(False),
    is_active: bool = Form(True),
    db: Session = Depends(get_db)
):
    """Редактирование пользователя"""
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")
    
    user.full_name = full_name
    user.employee_id = employee_id
    user.department = department
    user.region = region
    user.phone = phone
    user.email = email
    user.is_admin = is_admin
    user.is_active = is_active
    
    db.commit()
    
    return RedirectResponse(url="/users", status_code=303)


@app.post("/users/{user_id}/delete")
async def user_delete(request: Request, user_id: int, db: Session = Depends(get_db)):
    """Удаление пользователя"""
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")
    
    db.delete(user)
    db.commit()
    
    return RedirectResponse(url="/users", status_code=303)


# === МИГРАНТЫ ===
@app.get("/migrants", response_class=HTMLResponse)
async def migrants_list(request: Request, db: Session = Depends(get_db)):
    """Список мигрантов"""
    migrants = db.query(Migrant).filter(Migrant.deleted_at.is_(None)).all()
    return templates.TemplateResponse("migrants/list.html", {
        "request": request,
        "migrants": migrants,
    })


@app.get("/migrants/create", response_class=HTMLResponse)
async def migrant_create_form(request: Request):
    """Форма создания мигранта"""
    return templates.TemplateResponse("migrants/form.html", {
        "request": request,
        "migrant": None,
        "action": "create",
    })


@app.post("/migrants/create")
async def migrant_create(
    request: Request,
    full_name: str = Form(...),
    nationality: str = Form(...),
    passport_number: str = Form(...),
    status: str = Form(...),
    address: str = Form(None),
    city: str = Form(None),
    region: str = Form(None),
    latitude: float = Form(None),
    longitude: float = Form(None),
    phone: str = Form(None),
    visa_expiry_date: str = Form(None),
    departure_deadline: str = Form(None),
    db: Session = Depends(get_db)
):
    """Создание мигранта"""
    from datetime import datetime
    
    migrant = Migrant(
        full_name=full_name,
        nationality=nationality,
        passport_number=passport_number,
        status=status,
        address=address,
        city=city,
        region=region,
        latitude=latitude,
        longitude=longitude,
        phone=phone,
    )
    
    if visa_expiry_date:
        try:
            migrant.visa_expiry_date = datetime.strptime(visa_expiry_date, '%Y-%m-%d')
        except Exception as e:
            print(f"Error parsing visa_expiry_date: {e}")
    if departure_deadline:
        try:
            migrant.departure_deadline = datetime.strptime(departure_deadline, '%Y-%m-%d')
        except Exception as e:
            print(f"Error parsing departure_deadline: {e}")
    
    db.add(migrant)
    db.commit()
    
    return RedirectResponse(url="/migrants", status_code=303)


@app.get("/migrants/{migrant_id}/edit", response_class=HTMLResponse)
async def migrant_edit_form(request: Request, migrant_id: int, db: Session = Depends(get_db)):
    """Форма редактирования мигранта"""
    migrant = db.query(Migrant).filter(Migrant.id == migrant_id).first()
    if not migrant:
        raise HTTPException(status_code=404, detail="Мигрант не найден")
    
    return templates.TemplateResponse("migrants/form.html", {
        "request": request,
        "migrant": migrant,
        "action": "edit",
    })


@app.post("/migrants/{migrant_id}/edit")
async def migrant_edit(
    request: Request,
    migrant_id: int,
    full_name: str = Form(...),
    nationality: str = Form(...),
    passport_number: str = Form(...),
    status: str = Form(...),
    address: str = Form(None),
    city: str = Form(None),
    region: str = Form(None),
    latitude: float = Form(None),
    longitude: float = Form(None),
    phone: str = Form(None),
    visa_expiry_date: str = Form(None),
    departure_deadline: str = Form(None),
    db: Session = Depends(get_db)
):
    """Редактирование мигранта"""
    from datetime import datetime
    
    migrant = db.query(Migrant).filter(Migrant.id == migrant_id).first()
    if not migrant:
        raise HTTPException(status_code=404, detail="Мигрант не найден")
    
    migrant.full_name = full_name
    migrant.nationality = nationality
    migrant.passport_number = passport_number
    migrant.status = status
    migrant.address = address
    migrant.city = city
    migrant.region = region
    migrant.latitude = latitude
    migrant.longitude = longitude
    migrant.phone = phone
    
    if visa_expiry_date:
        migrant.visa_expiry_date = datetime.fromisoformat(visa_expiry_date.replace('Z', '+00:00'))
    if departure_deadline:
        migrant.departure_deadline = datetime.fromisoformat(departure_deadline.replace('Z', '+00:00'))
    
    db.commit()

    return RedirectResponse(url="/migrants", status_code=303)


@app.post("/migrants/{migrant_id}/delete")
async def migrant_delete(request: Request, migrant_id: int, db: Session = Depends(get_db)):
    """Удаление мигранта"""
    from datetime import datetime
    
    migrant = db.query(Migrant).filter(Migrant.id == migrant_id).first()
    if not migrant:
        raise HTTPException(status_code=404, detail="Мигрант не найден")
    
    # Мягкое удаление
    migrant.deleted_at = datetime.utcnow()
    db.commit()
    
    return RedirectResponse(url="/migrants", status_code=303)


# === ОТЧЁТЫ ===
@app.get("/reports", response_class=HTMLResponse)
async def reports_list(request: Request, db: Session = Depends(get_db)):
    """Список отчётов"""
    reports = db.query(Report).order_by(Report.visit_date.desc()).limit(100).all()
    return templates.TemplateResponse("reports/list.html", {
        "request": request,
        "reports": reports,
    })


# === УВЕДОМЛЕНИЯ ===
@app.get("/notifications", response_class=HTMLResponse)
async def notifications_list(request: Request, db: Session = Depends(get_db)):
    """Список уведомлений"""
    notifications = db.query(Notification).order_by(Notification.created_at.desc()).limit(100).all()
    return templates.TemplateResponse("notifications/list.html", {
        "request": request,
        "notifications": notifications,
    })


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(
        "admin_app:app",
        host="0.0.0.0",
        port=8001,
        reload=True
    )
