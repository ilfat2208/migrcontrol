"""
SQLAlchemy модели базы данных
"""
from datetime import datetime
from sqlalchemy import Column, Integer, String, DateTime, Boolean, Text, Date, Enum, DECIMAL, ForeignKey, JSON, UniqueConstraint, Index
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from app.core.database import Base


class User(Base):
    """Модель пользователя (участковый полицейский)"""
    __tablename__ = "users"
    
    id = Column(Integer, primary_key=True, index=True)
    username = Column(String(50), unique=True, nullable=False, index=True)
    password_hash = Column(String(255), nullable=False)
    full_name = Column(String(100), nullable=False)
    employee_id = Column(String(20), unique=True, nullable=False)
    department = Column(String(100), nullable=False)
    region = Column(String(50), nullable=False)
    phone = Column(String(20))
    email = Column(String(100))
    avatar_path = Column(String(255))
    auth_token = Column(String(500))
    token_expires_at = Column(DateTime)
    is_active = Column(Boolean, default=True, index=True)
    is_admin = Column(Boolean, default=False)
    last_login_at = Column(DateTime)
    last_activity_at = Column(DateTime)
    created_at = Column(DateTime, server_default=func.now())
    updated_at = Column(DateTime, server_default=func.now(), onupdate=func.now())
    
    # Связи
    notifications = relationship("Notification", back_populates="user", foreign_keys="Notification.user_id")
    reports = relationship("Report", back_populates="user", foreign_keys="Report.user_id")
    verified_reports = relationship("Report", back_populates="verifier", foreign_keys="Report.verified_by")
    assignments = relationship("MigrantAssignment", back_populates="user", foreign_keys="MigrantAssignment.user_id")
    assigned_by_me = relationship("MigrantAssignment", back_populates="assigner", foreign_keys="MigrantAssignment.assigned_by")


class Migrant(Base):
    """Модель мигранта"""
    __tablename__ = "migrants"
    
    id = Column(Integer, primary_key=True, index=True)
    full_name = Column(String(150), nullable=False)
    nationality = Column(String(50), nullable=False)
    passport_number = Column(String(30), nullable=False, index=True)
    passport_country = Column(String(50))
    birth_date = Column(Date)
    gender = Column(Enum('M', 'F'))
    visa_type = Column(String(50))
    visa_number = Column(String(50))
    visa_issue_date = Column(Date)
    visa_expiry_date = Column(Date, nullable=False, index=True)
    departure_deadline = Column(Date, nullable=False, index=True)
    status = Column(Enum('active', 'departed', 'overstayed', 'detained', 'unknown'), default='active', index=True)
    status_reason = Column(Text)
    address = Column(String(255))
    city = Column(String(100), index=True)
    region = Column(String(100), index=True)
    latitude = Column(DECIMAL(10, 8), index=True)
    longitude = Column(DECIMAL(11, 8), index=True)
    address_accuracy = Column(Enum('exact', 'building', 'street', 'city', 'approximate'), default='approximate')
    phone = Column(String(20))
    email = Column(String(100))
    photo_path = Column(String(255))
    fingerprints = Column(Boolean, default=False)
    notes = Column(Text)
    migration_db_id = Column(String(50), unique=True, index=True)
    last_sync_at = Column(DateTime)
    created_at = Column(DateTime, server_default=func.now())
    updated_at = Column(DateTime, server_default=func.now(), onupdate=func.now())
    deleted_at = Column(DateTime, index=True)
    
    # Связи
    notifications = relationship("Notification", back_populates="migrant")
    reports = relationship("Report", back_populates="migrant")
    assignments = relationship("MigrantAssignment", back_populates="migrant")


class MigrantAssignment(Base):
    """Назначение мигранта участковому"""
    __tablename__ = "migrant_assignments"
    
    id = Column(Integer, primary_key=True, index=True)
    migrant_id = Column(Integer, ForeignKey("migrants.id", ondelete="CASCADE"), nullable=False, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    assigned_at = Column(DateTime, server_default=func.now())
    assigned_by = Column(Integer, ForeignKey("users.id", ondelete="SET NULL"))
    is_active = Column(Boolean, default=True)
    notes = Column(Text)
    
    # Связи
    migrant = relationship("Migrant", back_populates="assignments")
    user = relationship("User", back_populates="assignments", foreign_keys=[user_id])
    assigner = relationship("User", back_populates="assigned_by_me", foreign_keys=[assigned_by])
    
    __table_args__ = (
        UniqueConstraint('migrant_id', 'is_active', name='unique_active_assignment'),
    )


class Notification(Base):
    """Модель уведомления"""
    __tablename__ = "notifications"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    migrant_id = Column(Integer, ForeignKey("migrants.id", ondelete="SET NULL"), index=True)
    title = Column(String(200), nullable=False)
    message = Column(Text, nullable=False)
    priority = Column(Enum('high', 'medium', 'low'), default='medium', index=True)
    type = Column(Enum('departure_reminder', 'visa_expiry', 'report_required', 'assignment', 'system', 'custom'), nullable=False, index=True)
    is_read = Column(Boolean, default=False, index=True)
    read_at = Column(DateTime)
    action_url = Column(String(255))
    push_sent = Column(Boolean, default=False)
    push_sent_at = Column(DateTime)
    created_at = Column(DateTime, server_default=func.now(), index=True)
    
    # Связи
    user = relationship("User", back_populates="notifications")
    migrant = relationship("Migrant", back_populates="notifications")


class Report(Base):
    """Модель отчёта (отработки)"""
    __tablename__ = "reports"
    
    id = Column(Integer, primary_key=True, index=True)
    migrant_id = Column(Integer, ForeignKey("migrants.id", ondelete="CASCADE"), nullable=False, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    migrant_status = Column(Enum('found', 'not_found', 'departed', 'detained', 'address_changed', 'other'), nullable=False, index=True)
    visit_date = Column(DateTime, nullable=False, index=True)
    address_visited = Column(String(255))
    coordinates_lat = Column(DECIMAL(10, 8))
    coordinates_lng = Column(DECIMAL(11, 8))
    comment = Column(Text)
    photos = Column(JSON)
    documents = Column(JSON)
    audio_recording_path = Column(String(255))
    witness_info = Column(Text)
    follow_up_required = Column(Boolean, default=False)
    follow_up_date = Column(Date)
    is_verified = Column(Boolean, default=False)
    verified_by = Column(Integer, ForeignKey("users.id", ondelete="SET NULL"))
    verified_at = Column(DateTime)
    created_at = Column(DateTime, server_default=func.now(), index=True)
    updated_at = Column(DateTime, server_default=func.now(), onupdate=func.now())
    
    # Связи
    migrant = relationship("Migrant", back_populates="reports", foreign_keys=[migrant_id])
    user = relationship("User", back_populates="reports", foreign_keys=[user_id])
    verifier = relationship("User", back_populates="verified_reports", foreign_keys=[verified_by])


class TranslationTemplate(Base):
    """Шаблоны переводов"""
    __tablename__ = "translation_templates"
    
    id = Column(Integer, primary_key=True, index=True)
    category = Column(String(50), nullable=False, index=True)
    name = Column(String(100), nullable=False)
    text_ru = Column(Text, nullable=False)
    text_kz = Column(Text)
    text_en = Column(Text)
    text_uz = Column(Text)
    text_ky = Column(Text)
    text_tj = Column(Text)
    is_active = Column(Boolean, default=True, index=True)
    usage_count = Column(Integer, default=0)
    created_at = Column(DateTime, server_default=func.now())


class TranslationLog(Base):
    """История переводов"""
    __tablename__ = "translation_logs"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    source_text = Column(Text, nullable=False)
    translated_text = Column(Text, nullable=False)
    source_lang = Column(String(10), default='ru', index=True)
    target_lang = Column(String(10), default='en', index=True)
    translation_method = Column(Enum('text', 'voice', 'template'), nullable=False)
    service_used = Column(String(50))
    confidence_score = Column(DECIMAL(3, 2))
    created_at = Column(DateTime, server_default=func.now(), index=True)


class AuditLog(Base):
    """Аудит действий"""
    __tablename__ = "audit_logs"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="SET NULL"), index=True)
    action = Column(String(100), nullable=False, index=True)
    entity_type = Column(String(50), index=True)
    entity_id = Column(Integer, index=True)
    old_values = Column(JSON)
    new_values = Column(JSON)
    ip_address = Column(String(45))
    user_agent = Column(String(500))
    request_path = Column(String(255))
    request_method = Column(String(10))
    status_code = Column(Integer)
    error_message = Column(Text)
    created_at = Column(DateTime, server_default=func.now(), index=True)


class UserSession(Base):
    """Сессии пользователей"""
    __tablename__ = "user_sessions"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    session_token = Column(String(500), unique=True, nullable=False, index=True)
    device_id = Column(String(100))
    device_name = Column(String(100))
    os_version = Column(String(50))
    app_version = Column(String(20))
    ip_address = Column(String(45))
    is_active = Column(Boolean, default=True, index=True)
    expires_at = Column(DateTime, nullable=False, index=True)
    last_activity_at = Column(DateTime)
    created_at = Column(DateTime, server_default=func.now())


class SystemSetting(Base):
    """Настройки системы"""
    __tablename__ = "system_settings"
    
    id = Column(Integer, primary_key=True, index=True)
    setting_key = Column(String(100), unique=True, nullable=False, index=True)
    setting_value = Column(Text, nullable=False)
    setting_type = Column(Enum('string', 'number', 'boolean', 'json'), default='string')
    description = Column(String(255))
    is_public = Column(Boolean, default=False, index=True)
    updated_at = Column(DateTime, server_default=func.now(), onupdate=func.now())
    updated_by = Column(Integer, ForeignKey("users.id", ondelete="SET NULL"))
