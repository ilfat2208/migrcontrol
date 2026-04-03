"""
API роуты для авторизации
"""
from fastapi import APIRouter, Depends, HTTPException, status, Request
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from sqlalchemy.orm import Session
from datetime import datetime, timedelta
from typing import Annotated
import uuid

from app.core.database import get_db
from app.core.security import verify_password, get_password_hash, create_access_token, create_refresh_token, verify_token
from app.models.models import User, UserSession, AuditLog
from app.schemas.schemas import (
    UserCreate, UserLogin, UserResponse, Token, 
    TokenData, MessageResponse
)
from app.core.config import settings

router = APIRouter(prefix="/auth", tags=["Авторизация"])

security = HTTPBearer(auto_error=False)


async def get_current_user(
    credentials: Annotated[HTTPAuthorizationCredentials, Depends(security)],
    db: Session = Depends(get_db)
) -> User:
    """Получение текущего авторизованного пользователя"""
    if credentials is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Токен авторизации не предоставлен",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    token = credentials.credentials
    payload = verify_token(token, "access")
    
    if payload is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Неверный или истёкший токен",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    user_id = payload.get("sub")
    if user_id is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Неверный токен",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    user = db.query(User).filter(User.id == int(user_id), User.is_active == True).first()
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Пользователь не найден",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    # Обновляем время активности
    user.last_activity_at = datetime.utcnow()
    db.commit()
    
    return user


@router.post("/register", response_model=UserResponse, status_code=status.HTTP_201_CREATED)
async def register(user_data: UserCreate, db: Session = Depends(get_db)):
    """Регистрация нового пользователя"""
    # Проверка существования пользователя
    existing_user = db.query(User).filter(
        (User.username == user_data.username) | (User.employee_id == user_data.employee_id)
    ).first()
    
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Пользователь с таким username или employee_id уже существует"
        )
    
    # Создание пользователя
    hashed_password = get_password_hash(user_data.password)
    db_user = User(
        username=user_data.username,
        password_hash=hashed_password,
        full_name=user_data.full_name,
        employee_id=user_data.employee_id,
        department=user_data.department,
        region=user_data.region,
        phone=user_data.phone,
        email=user_data.email,
    )
    
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    
    # Логирование
    audit_log = AuditLog(
        action="USER_REGISTERED",
        entity_type="user",
        entity_id=db_user.id,
        ip_address="unknown"
    )
    db.add(audit_log)
    db.commit()
    
    return db_user


@router.post("/login", response_model=Token)
async def login(login_data: UserLogin, request: Request, db: Session = Depends(get_db)):
    """Вход в систему"""
    # Поиск пользователя
    user = db.query(User).filter(User.username == login_data.username).first()
    
    if user is None or not verify_password(login_data.password, user.password_hash):
        # Логирование неудачной попытки
        audit_log = AuditLog(
            action="LOGIN_FAILED",
            entity_type="user",
            entity_id=user.id if user else None,
            ip_address=request.client.host,
            request_path="/api/auth/login",
            error_message="Неверный username или пароль"
        )
        db.add(audit_log)
        db.commit()
        
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Неверный username или пароль",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Учётная запись заблокирована"
        )
    
    # Создание токенов
    access_token = create_access_token(
        data={"sub": user.id, "username": user.username},
        expires_delta=timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    )
    refresh_token = create_refresh_token(
        data={"sub": user.id, "username": user.username}
    )
    
    # Обновление данных пользователя
    user.auth_token = access_token
    user.token_expires_at = datetime.utcnow() + timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    user.last_login_at = datetime.utcnow()
    user.last_activity_at = datetime.utcnow()
    
    # Создание сессии
    session = UserSession(
        user_id=user.id,
        session_token=access_token,
        device_id=str(uuid.uuid4()),  # В реальном приложении - из запроса
        device_name="Mobile Device",
        ip_address=request.client.host,
        expires_at=datetime.utcnow() + timedelta(days=settings.REFRESH_TOKEN_EXPIRE_DAYS)
    )
    db.add(session)
    
    # Логирование успешного входа
    audit_log = AuditLog(
        action="LOGIN_SUCCESS",
        entity_type="user",
        entity_id=user.id,
        ip_address=request.client.host,
        request_path="/api/auth/login"
    )
    db.add(audit_log)
    
    db.commit()
    
    return Token(
        access_token=access_token,
        refresh_token=refresh_token,
        token_type="bearer",
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60
    )


@router.post("/refresh", response_model=Token)
async def refresh_token(token_data: dict, db: Session = Depends(get_db)):
    """Обновление access токена"""
    refresh_token = token_data.get("refresh_token")
    
    if not refresh_token:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Refresh token не предоставлен"
        )
    
    payload = verify_token(refresh_token, "refresh")
    if payload is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Неверный refresh token"
        )
    
    user_id = payload.get("sub")
    user = db.query(User).filter(User.id == int(user_id), User.is_active == True).first()
    
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Пользователь не найден"
        )
    
    # Создание новых токенов
    new_access_token = create_access_token(
        data={"sub": user.id, "username": user.username},
        expires_delta=timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    )
    new_refresh_token = create_refresh_token(
        data={"sub": user.id, "username": user.username}
    )
    
    # Обновление сессии
    session = db.query(UserSession).filter(UserSession.session_token == refresh_token).first()
    if session:
        session.session_token = new_access_token
        session.expires_at = datetime.utcnow() + timedelta(days=settings.REFRESH_TOKEN_EXPIRE_DAYS)
    
    user.auth_token = new_access_token
    db.commit()
    
    return Token(
        access_token=new_access_token,
        refresh_token=new_refresh_token,
        token_type="bearer",
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60
    )


@router.post("/logout", response_model=MessageResponse)
async def logout(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db)
):
    """Выход из системы"""
    # Деактивация сессии
    db.query(UserSession).filter(
        UserSession.user_id == current_user.id,
        UserSession.session_token == current_user.auth_token
    ).update({"is_active": False})
    
    current_user.auth_token = None
    current_user.token_expires_at = None
    
    # Логирование
    audit_log = AuditLog(
        action="LOGOUT",
        entity_type="user",
        entity_id=current_user.id,
    )
    db.add(audit_log)
    db.commit()
    
    return {"message": "Выход выполнен успешно"}


@router.get("/me", response_model=UserResponse)
async def get_current_user_info(
    current_user: Annotated[User, Depends(get_current_user)]
):
    """Получение информации о текущем пользователе"""
    return current_user
