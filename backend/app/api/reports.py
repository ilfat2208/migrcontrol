"""
API роуты для отчётов (отработок)
"""
from fastapi import APIRouter, Depends, HTTPException, status, Query, UploadFile, File, Form
from sqlalchemy.orm import Session
from sqlalchemy import desc, func
from datetime import datetime, date
from typing import Annotated, Optional, List
import os
import uuid
from app.core.database import get_db
from app.models.models import Report, Migrant, MigrantAssignment, User, AuditLog
from app.schemas.schemas import (
    ReportCreate, ReportUpdate, ReportResponse, PaginatedResponse, MessageResponse
)
from app.api.auth import get_current_user
from app.core.config import settings

router = APIRouter(prefix="/reports", tags=["Отчёты"])

# Директория для загрузки файлов
UPLOAD_DIR = os.path.join(os.path.dirname(__file__), "..", "..", settings.UPLOAD_DIR, "reports")
os.makedirs(UPLOAD_DIR, exist_ok=True)


@router.get("", response_model=PaginatedResponse)
async def get_reports(
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    migrant_id: Optional[int] = None,
    status_filter: Optional[str] = Query(None, alias="status"),
    date_from: Optional[date] = None,
    date_to: Optional[date] = None,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Получение списка отчётов"""
    query = db.query(Report)
    
    # Фильтр по мигранту
    if migrant_id:
        query = query.filter(Report.migrant_id == migrant_id)
    
    # Фильтр по статусу
    if status_filter:
        query = query.filter(Report.migrant_status == status_filter)
    
    # Фильтр по датам
    if date_from:
        query = query.filter(Report.visit_date >= datetime.combine(date_from, datetime.min.time()))
    if date_to:
        query = query.filter(Report.visit_date <= datetime.combine(date_to, datetime.max.time()))
    
    # Если не админ - показываем только свои отчёты
    if not current_user.is_admin:
        query = query.filter(Report.user_id == current_user.id)
    
    total = query.count()
    reports = query.order_by(desc(Report.visit_date)).offset(skip).limit(limit).all()
    
    return PaginatedResponse(
        items=[ReportResponse.model_validate(r) for r in reports],
        total=total,
        page=(skip // limit) + 1,
        page_size=limit,
        pages=(total + limit - 1) // limit
    )


@router.get("/{report_id}", response_model=ReportResponse)
async def get_report(
    report_id: int,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Получение конкретного отчёта"""
    report = db.query(Report).filter(Report.id == report_id).first()
    
    if report is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Отчёт не найден"
        )
    
    # Проверка доступа
    if not current_user.is_admin and report.user_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Нет доступа к данному отчёту"
        )
    
    return report


@router.post("", response_model=ReportResponse, status_code=status.HTTP_201_CREATED)
async def create_report(
    migrant_id: int = Form(...),
    migrant_status: str = Form(...),
    visit_date: datetime = Form(...),
    address_visited: Optional[str] = Form(None),
    latitude: Optional[float] = Form(None),
    longitude: Optional[float] = Form(None),
    comment: Optional[str] = Form(None),
    follow_up_required: bool = Form(False),
    follow_up_date: Optional[date] = Form(None),
    photos: List[UploadFile] = File(default=[]),
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Создание нового отчёта с фотофиксацией"""
    # Проверка существования мигранта
    migrant = db.query(Migrant).filter(
        Migrant.id == migrant_id,
        Migrant.deleted_at.is_(None)
    ).first()
    
    if migrant is None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Мигрант не найден"
        )
    
    # Проверка доступа
    if not current_user.is_admin:
        assignment = db.query(MigrantAssignment).filter(
            MigrantAssignment.migrant_id == migrant_id,
            MigrantAssignment.user_id == current_user.id,
            MigrantAssignment.is_active == True
        ).first()
        
        if not assignment:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Нет доступа для создания отчёта по этому мигранту"
            )
    
    # Загрузка фото
    photo_paths = []
    for photo in photos:
        if photo.filename:
            # Генерация уникального имени файла
            file_ext = os.path.splitext(photo.filename)[1]
            file_name = f"{uuid.uuid4()}{file_ext}"
            file_path = os.path.join(UPLOAD_DIR, file_name)
            
            # Сохранение файла
            with open(file_path, "wb") as buffer:
                buffer.write(await photo.read())
            
            photo_paths.append(f"/uploads/reports/{file_name}")
    
    # Создание отчёта
    db_report = Report(
        migrant_id=migrant_id,
        user_id=current_user.id,
        migrant_status=migrant_status,
        visit_date=visit_date,
        address_visited=address_visited,
        coordinates_lat=latitude,
        coordinates_lng=longitude,
        comment=comment,
        photos=photo_paths if photo_paths else None,
        follow_up_required=follow_up_required,
        follow_up_date=follow_up_date
    )
    db.add(db_report)
    
    # Обновление статуса мигранта если нужно
    if migrant_status in ["departed", "detained"]:
        status_reason = "Покинул страну" if migrant_status == "departed" else "Задержан"
        migrant.status = migrant_status
        migrant.status_reason = status_reason
    
    # Логирование
    audit_log = AuditLog(
        action="REPORT_CREATED",
        entity_type="report",
        entity_id=db_report.id,
        user_id=current_user.id,
        new_values={"migrant_id": migrant_id, "migrant_status": migrant_status}
    )
    db.add(audit_log)
    
    db.commit()
    db.refresh(db_report)
    
    return db_report


@router.put("/{report_id}", response_model=ReportResponse)
async def update_report(
    report_id: int,
    report_data: ReportUpdate,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Обновление отчёта"""
    report = db.query(Report).filter(Report.id == report_id).first()
    
    if report is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Отчёт не найден"
        )
    
    # Проверка доступа
    if not current_user.is_admin and report.user_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Нет доступа к редактированию этого отчёта"
        )
    
    # Обновление данных
    update_data = report_data.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(report, field, value)
    
    # Логирование
    audit_log = AuditLog(
        action="REPORT_UPDATED",
        entity_type="report",
        entity_id=report_id,
        user_id=current_user.id,
        new_values=update_data
    )
    db.add(audit_log)
    
    db.commit()
    db.refresh(report)
    
    return report


@router.delete("/{report_id}", response_model=MessageResponse)
async def delete_report(
    report_id: int,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Удаление отчёта"""
    report = db.query(Report).filter(Report.id == report_id).first()
    
    if report is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Отчёт не найден"
        )
    
    # Проверка доступа (только админ или автор)
    if not current_user.is_admin and report.user_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Нет доступа к удалению этого отчёта"
        )
    
    # Удаление файлов
    if report.photos:
        for photo_path in report.photos:
            try:
                full_path = os.path.join(os.path.dirname(__file__), "..", "..", photo_path.lstrip("/"))
                if os.path.exists(full_path):
                    os.remove(full_path)
            except Exception:
                pass
    
    db.delete(report)
    
    # Логирование
    audit_log = AuditLog(
        action="REPORT_DELETED",
        entity_type="report",
        entity_id=report_id,
        user_id=current_user.id
    )
    db.add(audit_log)
    
    db.commit()
    
    return {"message": "Отчёт успешно удалён"}


@router.get("/stats/summary")
async def get_reports_summary(
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Статистика по отчётам"""
    query = db.query(Report)
    
    if not current_user.is_admin:
        query = query.filter(Report.user_id == current_user.id)
    
    today = datetime.now().date()
    
    # Всего отчётов
    total = query.count()
    
    # За сегодня
    today_count = query.filter(
        func.date(Report.visit_date) == today
    ).count()
    
    # За неделю
    from datetime import timedelta
    week_ago = today - timedelta(days=7)
    week_count = query.filter(
        Report.visit_date >= datetime.combine(week_ago, datetime.min.time())
    ).count()
    
    # По статусам
    status_counts = db.query(
        Report.migrant_status,
        func.count(Report.id)
    ).group_by(Report.migrant_status).all()
    
    return {
        "total": total,
        "today": today_count,
        "this_week": week_count,
        "by_status": {status: count for status, count in status_counts}
    }
