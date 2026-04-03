"""
API роуты для работы с мигрантами
"""
from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from sqlalchemy import or_, and_
from datetime import date, timedelta
from typing import Annotated, Optional
from app.core.database import get_db
from app.models.models import Migrant, MigrantAssignment, User, Notification, AuditLog
from app.schemas.schemas import (
    MigrantCreate, MigrantUpdate, MigrantResponse, MigrantShort,
    PaginatedResponse, NotificationCreate, NotificationPriorityEnum, NotificationTypeEnum
)
from app.api.auth import get_current_user

router = APIRouter(prefix="/migrants", tags=["Мигранты"])


@router.get("", response_model=PaginatedResponse)
async def get_migrants_list(
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    status_filter: Optional[str] = Query(None, alias="status"),
    region: Optional[str] = None,
    city: Optional[str] = None,
    search: Optional[str] = None,
    departure_before: Optional[date] = None,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Получение списка мигрантов с фильтрацией"""
    query = db.query(Migrant).filter(Migrant.deleted_at.is_(None))
    
    # Фильтр по статусу
    if status_filter:
        query = query.filter(Migrant.status == status_filter)
    
    # Фильтр по региону
    if region:
        query = query.filter(Migrant.region == region)
    
    # Фильтр по городу
    if city:
        query = query.filter(Migrant.city == city)
    
    # Поиск по ФИО и паспорту
    if search:
        search_term = f"%{search}%"
        query = query.filter(
            or_(
                Migrant.full_name.ilike(search_term),
                Migrant.passport_number.ilike(search_term),
                Migrant.nationality.ilike(search_term)
            )
        )
    
    # Фильтр по дате выезда
    if departure_before:
        query = query.filter(Migrant.departure_deadline <= departure_before)
    
    # Если не админ - показываем только назначенных мигрантов
    if not current_user.is_admin:
        assigned_ids = db.query(MigrantAssignment.migrant_id).filter(
            MigrantAssignment.user_id == current_user.id,
            MigrantAssignment.is_active == True
        ).subquery()
        query = query.filter(Migrant.id.in_(assigned_ids))
    
    # Получение общего количества
    total = query.count()
    
    # Получение данных с пагинацией
    migrants = query.order_by(Migrant.departure_deadline.asc()).offset(skip).limit(limit).all()
    
    return PaginatedResponse(
        items=[MigrantShort.model_validate(m) for m in migrants],
        total=total,
        page=(skip // limit) + 1,
        page_size=limit,
        pages=(total + limit - 1) // limit
    )


@router.get("/expiring-soon", response_model=list[MigrantShort])
async def get_expiring_soon(
    days: int = Query(7, ge=1, le=30),
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Мигранты с истекающим сроком пребывания"""
    today = date.today()
    end_date = today + timedelta(days=days)
    
    query = db.query(Migrant).filter(
        Migrant.deleted_at.is_(None),
        Migrant.departure_deadline.between(today, end_date),
        Migrant.status == "active"
    )
    
    if not current_user.is_admin:
        assigned_ids = db.query(MigrantAssignment.migrant_id).filter(
            MigrantAssignment.user_id == current_user.id,
            MigrantAssignment.is_active == True
        ).subquery()
        query = query.filter(Migrant.id.in_(assigned_ids))
    
    migrants = query.order_by(Migrant.departure_deadline.asc()).all()
    return [MigrantShort.model_validate(m) for m in migrants]


@router.get("/overstayed", response_model=list[MigrantShort])
async def get_overstayed_migrants(
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Мигранты с просроченным сроком пребывания"""
    today = date.today()
    
    query = db.query(Migrant).filter(
        Migrant.deleted_at.is_(None),
        Migrant.departure_deadline < today,
        Migrant.status.in_(["active", "unknown"])
    )
    
    if not current_user.is_admin:
        assigned_ids = db.query(MigrantAssignment.migrant_id).filter(
            MigrantAssignment.user_id == current_user.id,
            MigrantAssignment.is_active == True
        ).subquery()
        query = query.filter(Migrant.id.in_(assigned_ids))
    
    migrants = query.order_by(Migrant.departure_deadline.asc()).all()
    return [MigrantShort.model_validate(m) for m in migrants]


@router.get("/{migrant_id}", response_model=MigrantResponse)
async def get_migrant(
    migrant_id: int,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Получение информации о мигранте"""
    migrant = db.query(Migrant).filter(
        Migrant.id == migrant_id,
        Migrant.deleted_at.is_(None)
    ).first()
    
    if migrant is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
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
                detail="Нет доступа к информации о данном мигранте"
            )
    
    return migrant


@router.post("", response_model=MigrantResponse, status_code=status.HTTP_201_CREATED)
async def create_migrant(
    migrant_data: MigrantCreate,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Создание нового мигранта"""
    # Проверка существующего паспорта
    existing = db.query(Migrant).filter(
        Migrant.passport_number == migrant_data.passport_number,
        Migrant.deleted_at.is_(None)
    ).first()
    
    if existing:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Мигрант с таким номером паспорта уже существует"
        )
    
    db_migrant = Migrant(**migrant_data.model_dump())
    db.add(db_migrant)
    
    # Назначаем мигранта текущему пользователю
    assignment = MigrantAssignment(
        migrant_id=db_migrant.id,
        user_id=current_user.id,
        assigned_by=current_user.id
    )
    db.add(assignment)
    
    # Создаём уведомление
    notification = Notification(
        user_id=current_user.id,
        migrant_id=db_migrant.id,
        title="Новый мигрант",
        message=f"Вам назначен мигрант: {db_migrant.full_name}",
        type="assignment",
        priority="medium"
    )
    db.add(notification)
    
    # Логирование
    audit_log = AuditLog(
        action="MIGRANT_CREATED",
        entity_type="migrant",
        entity_id=db_migrant.id,
        new_values=migrant_data.model_dump()
    )
    db.add(audit_log)
    
    db.commit()
    db.refresh(db_migrant)
    
    return db_migrant


@router.put("/{migrant_id}", response_model=MigrantResponse)
async def update_migrant(
    migrant_id: int,
    migrant_data: MigrantUpdate,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Обновление информации о мигранте"""
    migrant = db.query(Migrant).filter(
        Migrant.id == migrant_id,
        Migrant.deleted_at.is_(None)
    ).first()
    
    if migrant is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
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
                detail="Нет доступа к редактированию данного мигранта"
            )
    
    # Обновление данных
    update_data = migrant_data.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(migrant, field, value)
    
    # Логирование изменений
    audit_log = AuditLog(
        action="MIGRANT_UPDATED",
        entity_type="migrant",
        entity_id=migrant_id,
        new_values=update_data
    )
    db.add(audit_log)
    
    db.commit()
    db.refresh(migrant)
    
    return migrant


@router.delete("/{migrant_id}", response_model=dict)
async def delete_migrant(
    migrant_id: int,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Удаление мигранта (soft delete)"""
    migrant = db.query(Migrant).filter(
        Migrant.id == migrant_id,
        Migrant.deleted_at.is_(None)
    ).first()
    
    if migrant is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Мигрант не найден"
        )
    
    # Проверка доступа (только админ)
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Только администратор может удалять мигрантов"
        )
    
    # Soft delete
    from datetime import datetime
    migrant.deleted_at = datetime.utcnow()
    
    # Логирование
    audit_log = AuditLog(
        action="MIGRANT_DELETED",
        entity_type="migrant",
        entity_id=migrant_id
    )
    db.add(audit_log)
    
    db.commit()
    
    return {"message": "Мигрант успешно удалён"}


@router.get("/{migrant_id}/location")
async def get_migrant_location(
    migrant_id: int,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Получение геолокации мигранта"""
    migrant = db.query(Migrant).filter(
        Migrant.id == migrant_id,
        Migrant.deleted_at.is_(None)
    ).first()
    
    if migrant is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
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
                detail="Нет доступа"
            )
    
    return {
        "migrant_id": migrant_id,
        "address": migrant.address,
        "latitude": float(migrant.latitude) if migrant.latitude else None,
        "longitude": float(migrant.longitude) if migrant.longitude else None,
        "accuracy": migrant.address_accuracy
    }
