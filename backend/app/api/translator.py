"""
API роуты для переводчика
"""
from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from typing import Annotated, Optional, List
import httpx
from app.core.database import get_db
from app.models.models import TranslationTemplate, TranslationLog, User
from app.schemas.schemas import (
    TranslationRequest, TranslationResponse, 
    TranslationTemplateResponse, MessageResponse
)
from app.api.auth import get_current_user
from app.core.config import settings

router = APIRouter(prefix="/translator", tags=["Переводчик"])


# Сервисы перевода
async def translate_with_google(text: str, source: str, target: str) -> tuple[str, float]:
    """Перевод через Google Translate API"""
    if not settings.GOOGLE_TRANSLATE_API_KEY:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Google Translate API ключ не настроен"
        )
    
    url = "https://translation.googleapis.com/language/translate/v2"
    params = {
        "key": settings.GOOGLE_TRANSLATE_API_KEY,
        "q": text,
        "source": source,
        "target": target,
        "format": "text"
    }
    
    async with httpx.AsyncClient() as client:
        response = await client.post(url, params=params)
        if response.status_code != 200:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail="Ошибка сервиса перевода"
            )
        data = response.json()
        translated = data["data"]["translations"][0]["translatedText"]
        confidence = float(data["data"]["translations"][0].get("detectedSourceLanguageConfidence", 0.0))
        return translated, confidence


async def translate_with_yandex(text: str, source: str, target: str) -> tuple[str, float]:
    """Перевод через Яндекс.Переводчик API"""
    if not settings.YANDEX_TRANSLATE_API_KEY:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Yandex Translate API ключ не настроен"
        )
    
    url = "https://translate.api.cloud.yandex.net/translate/v2/translate"
    headers = {
        "Authorization": f"Api-Key {settings.YANDEX_TRANSLATE_API_KEY}",
        "Content-Type": "application/json"
    }
    json_data = {
        "texts": [text],
        "sourceLanguage": source,
        "targetLanguage": target,
        "format": "PLAIN_TEXT"
    }
    
    async with httpx.AsyncClient() as client:
        response = await client.post(url, headers=headers, json=json_data)
        if response.status_code != 200:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail="Ошибка сервиса перевода"
            )
        data = response.json()
        translated = data["translations"][0]["text"]
        return translated, 0.9  # Яндекс не возвращает confidence


async def translate_text_internal(text: str, source: str, target: str) -> tuple[str, float]:
    """Перевод через бесплатный API (MyMemory)"""
    import httpx
    
    # Пробуем бесплатный API MyMemory
    try:
        url = f"https://api.mymemory.translated.net/get?q={text}&langpair={source}|{target}"
        async with httpx.AsyncClient() as client:
            response = await client.get(url, timeout=10.0)
            if response.status_code == 200:
                data = response.json()
                translated = data.get("responseData", {}).get("translatedText", "")
                if translated and translated != text:
                    return translated, 0.8
    except Exception:
        pass
    
    # Fallback: расширенный словарь
    basic_dict = {
        "здравствуйте": {"en": "Hello", "uz": "Assalomu alaykum", "tj": "Салом", "ky": "Саламатсызбы", "kk": "Сәлеметсіз бе"},
        "привет": {"en": "Hello", "uz": "Salom", "tj": "Салом", "ky": "Салам", "kk": "Сәлем"},
        "спасибо": {"en": "Thank you", "uz": "Rahmat", "tj": "Раҳмат", "ky": "Рахмат", "kk": "Рақмет"},
        "документ": {"en": "Document", "uz": "Hujjat", "tj": "Ҳуҷҷат", "ky": "Документ", "kk": "Құжат"},
        "паспорт": {"en": "Passport", "uz": "Pasport", "tj": "Паспорт", "ky": "Паспорт", "kk": "Паспорт"},
    }

    text_lower = text.lower().strip()
    if text_lower in basic_dict and target in basic_dict[text_lower]:
        return basic_dict[text_lower][target], 0.5

    return f"[{target.upper()}] {text}", 0.1


@router.post("/translate", response_model=TranslationResponse)
async def translate(
    translation_data: TranslationRequest,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Текстовый перевод"""
    source = translation_data.source_lang
    target = translation_data.target_lang
    text = translation_data.text
    
    if not text.strip():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Текст для перевода не предоставлен"
        )
    
    # Выбор сервиса перевода
    service = settings.translation_service if hasattr(settings, 'translation_service') else 'internal'
    
    try:
        if service == 'google':
            translated, confidence = await translate_with_google(text, source, target)
        elif service == 'yandex':
            translated, confidence = await translate_with_yandex(text, source, target)
        else:
            translated, confidence = await translate_text_internal(text, source, target)
            service = 'internal'
    except HTTPException:
        # Fallback на внутренний переводчик
        translated, confidence = await translate_text_internal(text, source, target)
        service = 'internal'
    
    # Логирование перевода
    log = TranslationLog(
        user_id=current_user.id,
        source_text=text,
        translated_text=translated,
        source_lang=source,
        target_lang=target,
        translation_method="text",
        service_used=service,
        confidence_score=confidence
    )
    db.add(log)
    db.commit()
    
    return TranslationResponse(
        source_text=text,
        translated_text=translated,
        source_lang=source,
        target_lang=target,
        service_used=service,
        confidence_score=confidence
    )


@router.get("/templates", response_model=List[TranslationTemplateResponse])
async def get_templates(
    category: Optional[str] = Query(None),
    target_lang: Optional[str] = Query("en"),
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Получение шаблонных фраз"""
    query = db.query(TranslationTemplate).filter(TranslationTemplate.is_active == True)
    
    if category:
        query = query.filter(TranslationTemplate.category == category)
    
    templates = query.order_by(TranslationTemplate.category, TranslationTemplate.usage_count.desc()).all()
    
    # Увеличиваем счётчик использования
    for template in templates:
        template.usage_count += 1
    db.commit()
    
    return templates


@router.get("/templates/categories", response_model=List[str])
async def get_template_categories(
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Получение категорий шаблонов"""
    categories = db.query(TranslationTemplate.category).distinct().all()
    return [cat[0] for cat in categories if cat[0]]


@router.post("/templates", response_model=TranslationTemplateResponse, status_code=status.HTTP_201_CREATED)
async def create_template(
    template_data: TranslationTemplateResponse,
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Создание нового шаблона (только админ)"""
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Только администратор может создавать шаблоны"
        )
    
    db_template = TranslationTemplate(
        category=template_data.category,
        name=template_data.name,
        text_ru=template_data.text_ru,
        text_kz=template_data.text_kz,
        text_en=template_data.text_en,
        text_uz=template_data.text_uz,
        text_ky=template_data.text_ky,
        text_tj=template_data.text_tj
    )
    db.add(db_template)
    db.commit()
    db.refresh(db_template)
    
    return db_template


@router.get("/history", response_model=List[dict])
async def get_translation_history(
    limit: int = Query(20, ge=1, le=100),
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """История переводов пользователя"""
    logs = db.query(TranslationLog).filter(
        TranslationLog.user_id == current_user.id
    ).order_by(TranslationLog.created_at.desc()).limit(limit).all()
    
    return [
        {
            "id": log.id,
            "source_text": log.source_text,
            "translated_text": log.translated_text,
            "source_lang": log.source_lang,
            "target_lang": log.target_lang,
            "method": log.translation_method,
            "created_at": log.created_at.isoformat()
        }
        for log in logs
    ]


@router.post("/voice", response_model=TranslationResponse)
async def voice_translate(
    # В реальном приложении здесь будет загрузка аудиофайла
    text: str,
    source_lang: str = "ru",
    target_lang: str = "en",
    current_user: Annotated[User, Depends(get_current_user)] = None,
    db: Session = Depends(get_db)
):
    """Голосовой перевод (распознавание речи + перевод)"""
    # В прототипе просто используем текстовый перевод
    # В реальном приложении здесь будет интеграция с:
    # - Google Speech-to-Text
    # - Yandex SpeechKit
    # - или другим сервисом распознавания речи
    
    translation_request = TranslationRequest(
        text=text,
        source_lang=source_lang,
        target_lang=target_lang
    )
    
    # Логирование как голосовой перевод
    translated, confidence = await translate_text_internal(text, source_lang, target_lang)
    
    log = TranslationLog(
        user_id=current_user.id,
        source_text=text,
        translated_text=translated,
        source_lang=source_lang,
        target_lang=target_lang,
        translation_method="voice",
        service_used="internal",
        confidence_score=confidence
    )
    db.add(log)
    db.commit()
    
    return TranslationResponse(
        source_text=text,
        translated_text=translated,
        source_lang=source_lang,
        target_lang=target_lang,
        service_used="voice_recognition",
        confidence_score=confidence
    )
