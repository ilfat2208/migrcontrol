import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/api_service.dart';

/// Экран переводчика
class TranslatorScreen extends ConsumerStatefulWidget {
  const TranslatorScreen({super.key});

  @override
  ConsumerState<TranslatorScreen> createState() => _TranslatorScreenState();
}

class _TranslatorScreenState extends ConsumerState<TranslatorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _outputController = TextEditingController();

  String _sourceLang = 'ru';
  String _targetLang = 'uz';
  bool _isTranslating = false;
  String _translatedText = '';

  final List<Map<String, String>> _languages = [
    {'code': 'ru', 'name': 'Русский', 'flag': '🇷🇺'},
    {'code': 'uz', 'name': "O'zbek", 'flag': '🇺🇿'},
    {'code': 'tj', 'name': 'Тоҷикӣ', 'flag': '🇹🇯'},
    {'code': 'ky', 'name': 'Кыргызча', 'flag': '🇰🇬'},
    {'code': 'kk', 'name': 'Қазақша', 'flag': '🇰🇿'},
    {'code': 'en', 'name': 'English', 'flag': '🇬🇧'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _inputController.dispose();
    _outputController.dispose();
    super.dispose();
  }

  Future<void> _translate() async {
    if (_inputController.text.trim().isEmpty) return;

    setState(() => _isTranslating = true);

    try {
      final response = await ApiService.post('/translator/translate', {
        'text': _inputController.text,
        'source_lang': _sourceLang,
        'target_lang': _targetLang,
      });

      setState(() {
        _translatedText = response['translated_text'] ?? '';
        _isTranslating = false;
      });
    } catch (e) {
      setState(() => _isTranslating = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _swapLanguages() {
    setState(() {
      final temp = _sourceLang;
      _sourceLang = _targetLang;
      _targetLang = temp;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Переводчик'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.translate), text: 'Текст'),
            Tab(icon: Icon(Icons.mic), text: 'Голос'),
            Tab(icon: Icon(Icons.book), text: 'Шаблоны'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _TextTranslateTab(
            inputController: _inputController,
            sourceLang: _sourceLang,
            targetLang: _targetLang,
            languages: _languages,
            isTranslating: _isTranslating,
            translatedText: _translatedText,
            onTranslate: _translate,
            onSwapLanguages: _swapLanguages,
            onSourceLangChanged: (lang) => setState(() => _sourceLang = lang),
            onTargetLangChanged: (lang) => setState(() => _targetLang = lang),
          ),
          const _VoiceTranslateTab(),
          const _TemplatesTab(),
        ],
      ),
    );
  }
}

/// Вкладка текстового перевода
class _TextTranslateTab extends StatelessWidget {
  final TextEditingController inputController;
  final String sourceLang;
  final String targetLang;
  final List<Map<String, String>> languages;
  final bool isTranslating;
  final String translatedText;
  final VoidCallback onTranslate;
  final VoidCallback onSwapLanguages;
  final Function(String) onSourceLangChanged;
  final Function(String) onTargetLangChanged;

  const _TextTranslateTab({
    required this.inputController,
    required this.sourceLang,
    required this.targetLang,
    required this.languages,
    required this.isTranslating,
    required this.translatedText,
    required this.onTranslate,
    required this.onSwapLanguages,
    required this.onSourceLangChanged,
    required this.onTargetLangChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Выбор языков
          Row(
            children: [
              Expanded(
                child: _LanguageDropdown(
                  value: sourceLang,
                  label: 'С языка',
                  languages: languages,
                  onChanged: onSourceLangChanged,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.swap_horiz, size: 32),
                onPressed: onSwapLanguages,
                tooltip: 'Поменять языки',
              ),
              Expanded(
                child: _LanguageDropdown(
                  value: targetLang,
                  label: 'На язык',
                  languages: languages,
                  onChanged: onTargetLangChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Поле ввода
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        languages.firstWhere(
                          (l) => l['code'] == sourceLang,
                          orElse: () => {'name': ''},
                        )['name']!,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      if (inputController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () => inputController.clear(),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: inputController,
                    decoration: const InputDecoration(
                      hintText: 'Введите текст...',
                      border: InputBorder.none,
                    ),
                    maxLines: 5,
                    style: const TextStyle(fontSize: 18),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Кнопка перевода
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: inputController.text.isEmpty || isTranslating
                  ? null
                  : onTranslate,
              icon: isTranslating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.translate, size: 24),
              label: Text(
                isTranslating ? 'Перевожу...' : 'Перевести',
                style: const TextStyle(fontSize: 18),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Результат перевода
          if (translatedText.isNotEmpty)
            Card(
              color: Colors.green[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          languages.firstWhere(
                            (l) => l['code'] == targetLang,
                            orElse: () => {'name': ''},
                          )['name']!,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.copy),
                          onPressed: () {
                            // Копировать в буфер
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      translatedText,
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Выпадающий список языков
class _LanguageDropdown extends StatelessWidget {
  final String value;
  final String label;
  final List<Map<String, String>> languages;
  final Function(String) onChanged;

  const _LanguageDropdown({
    required this.value,
    required this.label,
    required this.languages,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: languages
          .map((lang) => DropdownMenuItem(
                value: lang['code'],
                child: Text('${lang['flag']} ${lang['name']}'),
              ))
          .toList(),
      onChanged: (val) {
        if (val != null) onChanged(val);
      },
    );
  }
}

/// Вкладка голосового перевода
class _VoiceTranslateTab extends StatefulWidget {
  const _VoiceTranslateTab();

  @override
  State<_VoiceTranslateTab> createState() => _VoiceTranslateTabState();
}

class _VoiceTranslateTabState extends State<_VoiceTranslateTab> {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _recognizedText = '';
  String _translatedText = '';
  String _sourceLang = 'ru';
  String _targetLang = 'uz';
  bool _isTranslating = false;

  final List<Map<String, String>> _languages = [
    {'code': 'ru', 'name': 'Русский', 'flag': '🇷🇺'},
    {'code': 'uz', 'name': "O'zbek", 'flag': '🇺🇿'},
    {'code': 'tj', 'name': 'Тоҷикӣ', 'flag': '🇹🇯'},
    {'code': 'ky', 'name': 'Кыргызча', 'flag': '🇰🇬'},
    {'code': 'kk', 'name': 'Қазақша', 'flag': '🇰🇿'},
  ];

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    bool available = await _speech.initialize();
    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Распознавание речи недоступно')),
        );
      }
      return;
    }

    setState(() => _isListening = true);

    _speech.listen(
      onResult: (result) async {
        setState(() {
          _recognizedText = result.recognizedWords;
        });

        if (result.finalResult) {
          setState(() {
            _isListening = false;
            _isTranslating = true;
          });

          try {
            final response = await ApiService.post('/translator/translate', {
              'text': _recognizedText,
              'source_lang': _sourceLang,
              'target_lang': _targetLang,
            });

            setState(() {
              _translatedText = response['translated_text'] ?? '';
              _isTranslating = false;
            });
          } catch (e) {
            setState(() => _isTranslating = false);
          }
        }
      },
      localeId: _sourceLang == 'ru' ? 'ru_RU' : 'uz_UZ',
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Выбор языков
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _sourceLang,
                  decoration: const InputDecoration(
                    labelText: 'Говорю на',
                    border: OutlineInputBorder(),
                  ),
                  items: _languages
                      .map((lang) => DropdownMenuItem(
                            value: lang['code'],
                            child: Text('${lang['flag']} ${lang['name']}'),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _sourceLang = val);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _targetLang,
                  decoration: const InputDecoration(
                    labelText: 'Перевожу на',
                    border: OutlineInputBorder(),
                  ),
                  items: _languages
                      .map((lang) => DropdownMenuItem(
                            value: lang['code'],
                            child: Text('${lang['flag']} ${lang['name']}'),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _targetLang = val);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Кнопка микрофона
          GestureDetector(
            onTap: _toggleListening,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: _isListening ? 140 : 120,
              height: _isListening ? 140 : 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isListening ? Colors.red : Theme.of(context).primaryColor,
                boxShadow: [
                  if (_isListening)
                    BoxShadow(
                      color: Colors.red.withOpacity(0.4),
                      blurRadius: 30,
                      spreadRadius: 10,
                    ),
                ],
              ),
              child: Icon(
                _isListening ? Icons.mic : Icons.mic_none,
                size: 60,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Статус
          Text(
            _isListening
                ? '🎤 Слушаю...'
                : _isTranslating
                    ? '⏳ Перевожу...'
                    : 'Нажмите для записи',
            style: TextStyle(
              fontSize: 18,
              color: _isListening ? Colors.red : Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 32),

          // Распознанный текст
          if (_recognizedText.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Распознано:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _recognizedText,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),

          // Переведённый текст
          if (_translatedText.isNotEmpty)
            Card(
              color: Colors.green[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Перевод:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green[700],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _translatedText,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Вкладка шаблонов
class _TemplatesTab extends StatefulWidget {
  const _TemplatesTab();

  @override
  State<_TemplatesTab> createState() => _TemplatesTabState();
}

class _TemplatesTabState extends State<_TemplatesTab> {
  String _selectedTargetLang = 'uz';
  bool _isLoading = false;
  List<Map<String, dynamic>> _templates = [];

  final List<Map<String, String>> _languages = [
    {'code': 'uz', 'name': "O'zbek", 'flag': '🇺🇿'},
    {'code': 'tj', 'name': 'Тоҷикӣ', 'flag': '🇹🇯'},
    {'code': 'ky', 'name': 'Кыргызча', 'flag': '🇰🇬'},
    {'code': 'kk', 'name': 'Қазақша', 'flag': '🇰🇿'},
    {'code': 'en', 'name': 'English', 'flag': '🇬🇧'},
  ];

  // Встроенные шаблоны
  final List<Map<String, dynamic>> _builtInTemplates = [
    {
      'category': 'Приветствие',
      'icon': Icons.waving_hand,
      'phrases': [
        {
          'ru': 'Здравствуйте! Я участковый полицейский.',
          'uz': 'Assalomu alaykum! Men uchastkovoy politsiyachiman.',
          'tj': 'Салом! Ман афсари полисияи маҳаллӣ ҳастам.',
          'ky': 'Саламатсызбы! Мен участкалык милиционермин.',
          'kk': 'Сәлеметсіз бе! Мен учаскелік полиция қызметкерімін.',
          'en': 'Hello! I am a district police officer.',
        },
        {
          'ru': 'Добрый день!',
          'uz': 'Yaxshi kun!',
          'tj': 'Рӯзи хуб!',
          'ky': 'Жакшы күн!',
          'kk': 'Қайырлы күн!',
          'en': 'Good day!',
        },
      ],
    },
    {
      'category': 'Проверка документов',
      'icon': Icons.badge,
      'phrases': [
        {
          'ru': 'Предъявите ваши документы, пожалуйста.',
          'uz': 'Hujjatlaringizni ko\'rsating, iltimos.',
          'tj': 'Ҳуҷҷатҳоятонро нишон диҳед, лутфан.',
          'ky': 'Документтериңизди көрсөтүңүз, сураныч.',
          'kk': 'Құжаттарыңызды көрсетіңізші, өтінемін.',
          'en': 'Show me your documents, please.',
        },
        {
          'ru': 'Мне нужен ваш паспорт.',
          'uz': 'Menga pasportingiz kerak.',
          'tj': 'Ба ман паспорти шумо лозим аст.',
          'ky': 'Мага паспортуңуз керек.',
          'kk': 'Маған паспортыңыз қажет.',
          'en': 'I need your passport.',
        },
        {
          'ru': 'Где ваша регистрация?',
          'uz': 'Ro\'yxatdan o\'tgan joyingiz qayerda?',
          'tj': 'Бақайд бақайд бақайд?',
          'ky': 'Каттоо болгон жериңиз кайда?',
          'kk': 'Тіркелген жеріңіз қайда?',
          'en': 'Where is your registration?',
        },
      ],
    },
    {
      'category': 'Адрес проживания',
      'icon': Icons.home,
      'phrases': [
        {
          'ru': 'Где вы проживаете?',
          'uz': 'Siz qayerda yashaysiz?',
          'tj': 'Шумо дар куҷо зиндагӣ мекунед?',
          'ky': 'Сиз кайда жашайсыз?',
          'kk': 'Сіз қайда тұрасыз?',
          'en': 'Where do you live?',
        },
        {
          'ru': 'Назовите ваш адрес.',
          'uz': 'Manzilingizni ayting.',
          'tj': 'Суроғаи худро ном баред.',
          'ky': 'Дарегиңизди айтыңыз.',
          'kk': 'Мекенжайыңызды айтыңыз.',
          'en': 'Tell me your address.',
        },
      ],
    },
    {
      'category': 'Выезд из страны',
      'icon': Icons.flight_takeoff,
      'phrases': [
        {
          'ru': 'Вы должны покинуть страну в течение 3 дней.',
          'uz': 'Siz 3 kun ichida mamlakatni tark etishingiz kerak.',
          'tj': 'Шумо бояд дар муддати 3 рӯз кишварро тарк кунед.',
          'ky': 'Сиз 3 күн ичинде өлкөдөн чыгышыңыз керек.',
          'kk': 'Сіз 3 күн ішінде елден шығуыңыз керек.',
          'en': 'You must leave the country within 3 days.',
        },
        {
          'ru': 'Когда вы планируете выехать?',
          'uz': 'Qachon chiqib ketishni rejalashtiryapsiz?',
          'tj': 'Кай вақт рафтанро нақша доред?',
          'ky': 'Качан чыгып кетүүнү пландап жатасыз?',
          'kk': 'Қашан шығуды жоспарлап отырсыз?',
          'en': 'When do you plan to leave?',
        },
      ],
    },
    {
      'category': 'Вопросы',
      'icon': Icons.help,
      'phrases': [
        {
          'ru': 'Вы понимаете?',
          'uz': 'Siz tushunasizmi?',
          'tj': 'Шумо мефаҳмед?',
          'ky': 'Сиз түшүнөсүзбү?',
          'kk': 'Сіз түсінесіз бе?',
          'en': 'Do you understand?',
        },
        {
          'ru': 'Есть ли у вас вопросы?',
          'uz': 'Savollaringiz bormi?',
          'tj': 'Саволҳо доред?',
          'ky': 'Суроолоруңуз барбы?',
          'kk': 'Сұрақтарыңыз бар ма?',
          'en': 'Do you have any questions?',
        },
      ],
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Выбор языка перевода
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Text('Перевод на: ', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedTargetLang,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: _languages
                      .map((lang) => DropdownMenuItem(
                            value: lang['code'],
                            child: Text('${lang['flag']} ${lang['name']}'),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedTargetLang = val);
                  },
                ),
              ),
            ],
          ),
        ),

        // Список шаблонов
        Expanded(
          child: ListView.builder(
            itemCount: _builtInTemplates.length,
            itemBuilder: (context, index) {
              final category = _builtInTemplates[index];
              return _TemplateCategoryCard(
                category: category,
                targetLang: _selectedTargetLang,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Карточка категории шаблонов
class _TemplateCategoryCard extends StatelessWidget {
  final Map<String, dynamic> category;
  final String targetLang;

  const _TemplateCategoryCard({
    required this.category,
    required this.targetLang,
  });

  @override
  Widget build(BuildContext context) {
    final phrases = category['phrases'] as List<Map<String, dynamic>>;
    final icon = category['icon'] as IconData;
    final categoryName = category['category'] as String;

    return ExpansionTile(
      leading: Icon(icon, color: Theme.of(context).primaryColor),
      title: Text(
        categoryName,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      children: phrases.map((phrase) {
        final translatedText = phrase[targetLang] ?? phrase['ru'];
        return ListTile(
          title: Text(phrase['ru'] as String),
          subtitle: Text(
            translatedText,
            style: TextStyle(
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.copy),
                onPressed: () {
                  // Копировать
                },
              ),
              IconButton(
                icon: const Icon(Icons.volume_up),
                onPressed: () {
                  // Озвучить
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
