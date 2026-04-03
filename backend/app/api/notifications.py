"""
API роуты для уведомлений
"""
from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from sqlalchemy import desc
from datetime import datetime
from typing import Annotated, Optional
from app.core.database import get_db
from app.models.models import Notification, User, MigrantAssignment
from app.schemas.schemas import (
    NotificationResponse, NotificationShort, NotificationCreate,
    PaginatedResponse, MessageResponse
)
from app.api.auth import get_current_user

router = APIRouter(prefix="/notifications", tags=["Уведомления"])


@router.get("", response_model=PaginatedResponse)
async def get_notifications(
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    is_read: Optional[bool] = None,
    priority: Optional[str] = None,
    type_filter: Optional[str] = Query(None, alias="type"),
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Получение списка уведомлений"""
    query = db.query(Notification).filter(Notification.user_id == current_user.id)
    
    if is_read is not None:
        query = query.filter(Notification.is_read == is_read)
    
    if priority:
        query = query.filter(Notification.priority == priority)
    
    if type_filter:
        query = query.filter(Notification.type == type_filter)
    
    total = query.count()
    notifications = query.order_by(desc(Notification.created_at)).offset(skip).limit(limit).all()
    
    return PaginatedResponse(
        items=[NotificationShort(**n.__dict__) for n in notifications],
        total=total,
        page=(skip // limit) + 1,
        page_size=limit,
        pages=(total + limit - 1) // limit
    )


@router.get("/unread-count")
async def get_unread_count(
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Количество непрочитанных уведомлений"""
    count = db.query(Notification).filter(
        Notification.user_id == current_user.id,
        Notification.is_read == False
    ).count()
    
    return {"unread_count": count}


@router.get("/{notification_id}", response_model=NotificationResponse)
async def get_notification(
    notification_id: int,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Получение конкретного уведомления"""
    notification = db.query(Notification).filter(
        Notification.id == notification_id,
        Notification.user_id == current_user.id
    ).first()
    
    if notification is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Уведомление не найдено"
        )
    
    return notification


@router.post("/mark-read", response_model=MessageResponse)
async def mark_notification_read(
    notification_ids: list[int],
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Отметка уведомлений как прочитанных"""
    updated = db.query(Notification).filter(
        Notification.id.in_(notification_ids),
        Notification.user_id == current_user.id,
        Notification.is_read == False
    ).update({
        Notification.is_read: True,
        Notification.read_at: datetime.utcnow()
    }, synchronize_session=False)
    
    db.commit()
    
    return {"message": f"Отмечено уведомлений: {updated}"}


@router.post("/mark-all-read", response_model=MessageResponse)
async def mark_all_read(
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Отметка всех уведомлений как прочитанных"""
    updated = db.query(Notification).filter(
        Notification.user_id == current_user.id,
        Notification.is_read == False
    ).update({
        Notification.is_read: True,
        Notification.read_at: datetime.utcnow()
    }, synchronize_session=False)
    
    db.commit()
    
    return {"message": f"Все уведомления ({updated}) отмечены как прочитанные"}


@router.delete("/{notification_id}", response_model=MessageResponse)
async def delete_notification(
    notification_id: int,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Удаление уведомления"""
    notification = db.query(Notification).filter(
        Notification.id == notification_id,
        Notification.user_id == current_user.id
    ).first()
    
    if notification is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Уведомление не найдено"
        )
    
    db.delete(notification)
    db.commit()
    
    return {"message": "Уведомление удалено"}


@router.post("", response_model=NotificationResponse, status_code=status.HTTP_201_CREATED)
async def create_notification(
    notification_data: NotificationCreate,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Создание уведомления (только админ)"""
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Только администратор может создавать уведомления"
        )
    
    # Проверка существования мигранта
    if notification_data.migrant_id:
        from app.models.models import Migrant
        migrant = db.query(Migrant).filter(
            Migrant.id == notification_data.migrant_id,
            Migrant.deleted_at.is_(None)
        ).first()
        
        if migrant is None:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Мигрант не найден"
            )
    
    db_notification = Notification(
        user_id=current_user.id,
        **notification_data.model_dump()
    )
    db.add(db_notification)
    db.commit()
    db.refresh(db_notification)
    
    return db_notification
