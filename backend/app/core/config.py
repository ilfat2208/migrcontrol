"""
Конфигурация приложения MigrControl Backend
"""
from pydantic_settings import BaseSettings
from typing import Optional
import os


class Settings(BaseSettings):
    """Настройки приложения"""
    
    # Приложение
    APP_NAME: str = "MigrControl API"
    APP_VERSION: str = "1.0.0"
    DEBUG: bool = True
    API_PREFIX: str = "/api"
    
    # База данных
    DB_HOST: str = "localhost"
    DB_PORT: int = 3306
    DB_NAME: str = "migrcontrol"
    DB_USER: str = "root"
    DB_PASSWORD: str = ""
    
    @property
    def DATABASE_URL(self) -> str:
        return f"mysql+pymysql://{self.DB_USER}:{self.DB_PASSWORD}@{self.DB_HOST}:{self.DB_PORT}/{self.DB_NAME}?charset=utf8mb4"
    
    # Безопасность
    SECRET_KEY: str = "your-secret-key-change-in-production"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 1440  # 24 часа
    REFRESH_TOKEN_EXPIRE_DAYS: int = 30
    
    # API ключи внешних сервисов
    GOOGLE_TRANSLATE_API_KEY: Optional[str] = None
    YANDEX_TRANSLATE_API_KEY: Optional[str] = None
    DEEPL_API_KEY: Optional[str] = None
    
    # Firebase
    FCM_PROJECT_ID: Optional[str] = None
    FCM_SERVICE_ACCOUNT_FILE: Optional[str] = None
    
    # Файлы
    UPLOAD_DIR: str = "uploads"
    MAX_FILE_SIZE_MB: int = 5
    
    # Лимиты
    RATE_LIMIT_PER_MINUTE: int = 60
    MAX_LOGIN_ATTEMPTS: int = 5
    
    class Config:
        env_file = ".env"
        case_sensitive = True


settings = Settings()
