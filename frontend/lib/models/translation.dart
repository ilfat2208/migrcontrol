/// Модель шаблона перевода
class TranslationTemplate {
  final int id;
  final String category;
  final String name;
  final String textRu;
  final String? textKz;
  final String? textEn;
  final String? textUz;
  final String? textKy;
  final String? textTj;
  final bool isActive;
  final int usageCount;

  TranslationTemplate({
    required this.id,
    required this.category,
    required this.name,
    required this.textRu,
    this.textKz,
    this.textEn,
    this.textUz,
    this.textKy,
    this.textTj,
    required this.isActive,
    required this.usageCount,
  });

  factory TranslationTemplate.fromJson(Map<String, dynamic> json) {
    return TranslationTemplate(
      id: json['id'],
      category: json['category'],
      name: json['name'],
      textRu: json['text_ru'],
      textKz: json['text_kz'],
      textEn: json['text_en'],
      textUz: json['text_uz'],
      textKy: json['text_ky'],
      textTj: json['text_tj'],
      isActive: json['is_active'] ?? true,
      usageCount: json['usage_count'] ?? 0,
    );
  }

  /// Получить перевод на целевом языке
  String? getTranslation(String langCode) {
    switch (langCode) {
      case 'ru':
        return textRu;
      case 'kz':
      case 'kk':
        return textKz;
      case 'en':
        return textEn;
      case 'uz':
        return textUz;
      case 'ky':
        return textKy;
      case 'tj':
        return textTj;
      default:
        return textEn;
    }
  }
}

/// Модель результата перевода
class TranslationResult {
  final String sourceText;
  final String translatedText;
  final String sourceLang;
  final String targetLang;
  final String serviceUsed;
  final double? confidenceScore;

  TranslationResult({
    required this.sourceText,
    required this.translatedText,
    required this.sourceLang,
    required this.targetLang,
    required this.serviceUsed,
    this.confidenceScore,
  });

  factory TranslationResult.fromJson(Map<String, dynamic> json) {
    return TranslationResult(
      sourceText: json['source_text'],
      translatedText: json['translated_text'],
      sourceLang: json['source_lang'],
      targetLang: json['target_lang'],
      serviceUsed: json['service_used'],
      confidenceScore: json['confidence_score'] != null
          ? double.parse(json['confidence_score'].toString())
          : null,
    );
  }
}

/// Категории шаблонов
class TranslationCategories {
  static const List<Map<String, String>> categories = [
    {'id': 'greeting', 'name': 'Приветствие', 'icon': 'wave'},
    {'id': 'document_check', 'name': 'Проверка документов', 'icon': 'description'},
    {'id': 'departure', 'name': 'Выезд из страны', 'icon': 'flight_takeoff'},
    {'id': 'address', 'name': 'Адрес', 'icon': 'location_on'},
    {'id': 'question', 'name': 'Вопросы', 'icon': 'help'},
    {'id': 'thank_you', 'name': 'Благодарность', 'icon': 'thumb_up'},
  ];
}
