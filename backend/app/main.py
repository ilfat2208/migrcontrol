"""
MigrControl Backend API
Главный файл приложения FastAPI
"""
from fastapi import FastAPI, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
import os

from app.core.config import settings
from app.core.database import engine, Base
from app.api import auth, migrants, notifications, reports, translator

# Создание таблиц базы данных
Base.metadata.create_all(bind=engine)

# Создание приложения FastAPI
app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    description="API для мобильной системы контроля мигрантов МВД РК",
    docs_url="/docs",
    redoc_url="/redoc"
)

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # В продакшене ограничить
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Подключение директории для загруженных файлов
uploads_path = os.path.join(os.path.dirname(__file__), "..", settings.UPLOAD_DIR)
os.makedirs(uploads_path, exist_ok=True)
app.mount("/uploads", StaticFiles(directory=uploads_path), name="uploads")


# Middleware для логирования запросов
@app.middleware("http")
async def log_requests(request: Request, call_next):
    response = await call_next(request)
    # Здесь можно добавить логирование в БД
    return response


# Обработчик исключений
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={
            "error": "Внутренняя ошибка сервера",
            "detail": str(exc) if settings.DEBUG else None
        }
    )


# Подключение роутов
app.include_router(auth.router, prefix=settings.API_PREFIX)
app.include_router(migrants.router, prefix=settings.API_PREFIX)
app.include_router(notifications.router, prefix=settings.API_PREFIX)
app.include_router(reports.router, prefix=settings.API_PREFIX)
app.include_router(translator.router, prefix=settings.API_PREFIX)


# Корневой endpoint
@app.get("/")
async def root():
    return {
        "name": settings.APP_NAME,
        "version": settings.APP_VERSION,
        "description": "API для мобильной системы контроля мигрантов МВД РК",
        "docs": "/docs",
        "redoc": "/redoc"
    }


@app.get("/health")
async def health_check():
    """Проверка здоровья API"""
    return {
        "status": "healthy",
        "version": settings.APP_VERSION
    }


@app.get("/api/public-settings")
async def get_public_settings():
    """Публичные настройки приложения"""
    from app.core.database import SessionLocal
    from app.models.models import SystemSetting
    
    db = SessionLocal()
    try:
        settings_list = db.query(SystemSetting).filter(
            SystemSetting.is_public == True
        ).all()
        
        return {
            setting.setting_key: setting.setting_value
            for setting in settings_list
        }
    finally:
        db.close()


# Запуск приложения
if __name__ == "__main__":
    import uvicorn
    uvicorn.run(
        "app.main:app",
        host="0.0.0.0",
        port=8000,
        reload=settings.DEBUG
    )
