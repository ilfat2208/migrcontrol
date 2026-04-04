"""
Pydantic схемы для API
"""
from datetime import datetime, date
from typing import Optional, List
from pydantic import BaseModel, EmailStr, Field, ConfigDict
from enum import Enum


# ========== ENUMS ==========

class GenderEnum(str, Enum):
    M = "M"
    F = "F"


class MigrantStatusEnum(str, Enum):
    active = "active"
    departed = "departed"
    overstayed = "overstayed"
    detained = "detained"
    unknown = "unknown"


class AddressAccuracyEnum(str, Enum):
    exact = "exact"
    building = "building"
    street = "street"
    city = "city"
    approximate = "approximate"


class NotificationPriorityEnum(str, Enum):
    high = "high"
    medium = "medium"
    low = "low"


class NotificationTypeEnum(str, Enum):
    departure_reminder = "departure_reminder"
    visa_expiry = "visa_expiry"
    report_required = "report_required"
    assignment = "assignment"
    system = "system"
    custom = "custom"


class ReportStatusEnum(str, Enum):
    found = "found"
    not_found = "not_found"
    departed = "departed"
    detained = "detained"
    address_changed = "address_changed"
    other = "other"


class TranslationMethodEnum(str, Enum):
    text = "text"
    voice = "voice"
    template = "template"


# ========== USER SCHEMAS ==========

class UserBase(BaseModel):
    username: str = Field(..., min_length=3, max_length=50)
    full_name: str = Field(..., min_length=1, max_length=100)
    employee_id: str = Field(..., min_length=1, max_length=20)
    department: str = Field(..., min_length=1, max_length=100)
    region: str = Field(..., min_length=1, max_length=50)
    phone: Optional[str] = None
    email: Optional[EmailStr] = None


class UserCreate(UserBase):
    password: str = Field(..., min_length=6)


class UserUpdate(BaseModel):
    full_name: Optional[str] = None
    department: Optional[str] = None
    region: Optional[str] = None
    phone: Optional[str] = None
    email: Optional[EmailStr] = None
    avatar_path: Optional[str] = None


class UserResponse(UserBase):
    model_config = ConfigDict(from_attributes=True)
    
    id: int
    is_active: bool
    is_admin: bool
    last_login_at: Optional[datetime] = None
    created_at: datetime


class UserLogin(BaseModel):
    username: str
    password: str


class Token(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int


class TokenData(BaseModel):
    user_id: Optional[int] = None
    username: Optional[str] = None


# ========== MIGRANT SCHEMAS ==========

class MigrantBase(BaseModel):
    full_name: str = Field(..., min_length=1, max_length=150)
    nationality: str = Field(..., min_length=1, max_length=50)
    passport_number: str = Field(..., min_length=1, max_length=30)
    passport_country: Optional[str] = None
    birth_date: Optional[date] = None
    gender: Optional[GenderEnum] = None
    visa_type: Optional[str] = None
    visa_number: Optional[str] = None
    visa_issue_date: Optional[date] = None
    visa_expiry_date: date
    departure_deadline: date
    status: MigrantStatusEnum = MigrantStatusEnum.active
    address: Optional[str] = None
    city: Optional[str] = None
    region: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    phone: Optional[str] = None
    email: Optional[EmailStr] = None
    notes: Optional[str] = None


class MigrantCreate(MigrantBase):
    pass


class MigrantUpdate(BaseModel):
    full_name: Optional[str] = None
    status: Optional[MigrantStatusEnum] = None
    status_reason: Optional[str] = None
    address: Optional[str] = None
    city: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    phone: Optional[str] = None
    notes: Optional[str] = None


class MigrantResponse(MigrantBase):
    model_config = ConfigDict(from_attributes=True)
    
    id: int
    address_accuracy: AddressAccuracyEnum
    photo_path: Optional[str] = None
    fingerprints: bool = False
    migration_db_id: Optional[str] = None
    last_sync_at: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime


class MigrantShort(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    full_name: str
    nationality: str
    passport_number: str
    departure_deadline: Optional[date] = None
    status: MigrantStatusEnum
    address: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None


# ========== NOTIFICATION SCHEMAS ==========

class NotificationBase(BaseModel):
    title: str = Field(..., min_length=1, max_length=200)
    message: str
    priority: NotificationPriorityEnum = NotificationPriorityEnum.medium
    type: NotificationTypeEnum


class NotificationCreate(NotificationBase):
    migrant_id: Optional[int] = None
    action_url: Optional[str] = None


class NotificationResponse(NotificationBase):
    model_config = ConfigDict(from_attributes=True)
    
    id: int
    user_id: int
    migrant_id: Optional[int] = None
    is_read: bool
    read_at: Optional[datetime] = None
    action_url: Optional[str] = None
    push_sent: bool
    created_at: datetime


class NotificationShort(BaseModel):
    id: int
    title: str
    message: str
    priority: NotificationPriorityEnum
    is_read: Optional[bool] = False
    created_at: datetime


# ========== REPORT SCHEMAS ==========

class ReportBase(BaseModel):
    migrant_status: ReportStatusEnum
    visit_date: datetime
    address_visited: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    comment: Optional[str] = None
    follow_up_required: bool = False
    follow_up_date: Optional[date] = None


class ReportCreate(ReportBase):
    migrant_id: int
    photos: Optional[List[str]] = None


class ReportUpdate(BaseModel):
    comment: Optional[str] = None
    follow_up_required: Optional[bool] = None
    follow_up_date: Optional[date] = None
    is_verified: Optional[bool] = None


class ReportResponse(ReportBase):
    model_config = ConfigDict(from_attributes=True)
    
    id: int
    migrant_id: int
    user_id: int
    photos: Optional[List[str]] = None
    documents: Optional[List[str]] = None
    witness_info: Optional[str] = None
    is_verified: bool
    verified_by: Optional[int] = None
    verified_at: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime


# ========== TRANSLATOR SCHEMAS ==========

class TranslationRequest(BaseModel):
    text: str
    source_lang: str = "ru"
    target_lang: str = "en"


class TranslationResponse(BaseModel):
    source_text: str
    translated_text: str
    source_lang: str
    target_lang: str
    service_used: str
    confidence_score: Optional[float] = None


class TranslationTemplateBase(BaseModel):
    category: str
    name: str
    text_ru: str


class TranslationTemplateResponse(TranslationTemplateBase):
    model_config = ConfigDict(from_attributes=True)
    
    id: int
    text_kz: Optional[str] = None
    text_en: Optional[str] = None
    text_uz: Optional[str] = None
    text_ky: Optional[str] = None
    text_tj: Optional[str] = None
    is_active: bool
    usage_count: int


# ========== AUDIT SCHEMAS ==========

class AuditLogResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    
    id: int
    user_id: Optional[int] = None
    action: str
    entity_type: Optional[str] = None
    entity_id: Optional[int] = None
    ip_address: Optional[str] = None
    request_path: Optional[str] = None
    status_code: Optional[int] = None
    created_at: datetime


# ========== STATISTICS SCHEMAS ==========

class OfficerStats(BaseModel):
    user_id: int
    full_name: str
    department: str
    region: str
    total_migrants: int
    active_migrants: int
    overstayed: int
    total_reports: int
    reports_this_week: int


class DashboardStats(BaseModel):
    total_migrants: int
    active_migrants: int
    overstayed_migrants: int
    expiring_soon: int
    total_reports_today: int
    unread_notifications: int


# ========== COMMON SCHEMAS ==========

class MessageResponse(BaseModel):
    message: str


class ErrorResponse(BaseModel):
    error: str
    detail: Optional[str] = None
    code: Optional[str] = None


class PaginatedResponse(BaseModel):
    items: List
    total: int
    page: int
    page_size: int
    pages: int
