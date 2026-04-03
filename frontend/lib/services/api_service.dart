import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:http_parser/http_parser.dart' show MediaType;

/// Сервис для работы с API
class ApiService {
  // static const String _baseUrl = 'http://localhost:8000/api';
  static const String _baseUrl = 'https://migrcontrol-api.onrender.com/api';
  static const String _storageKey = 'auth_token';
  
  static SharedPreferences? _prefs;
  static String? _token;
  
  /// Инициализация сервиса
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _token = _prefs?.getString(_storageKey);
  }
  
  /// Получение токена
  static Future<String?> getToken() async {
    _token = _prefs?.getString(_storageKey);
    return _token;
  }
  
  /// Сохранение токена
  static Future<void> saveToken(String token) async {
    _token = token;
    await _prefs?.setString(_storageKey, token);
  }
  
  /// Удаление токена
  static Future<void> clearToken() async {
    _token = null;
    await _prefs?.remove(_storageKey);
  }
  
  /// Проверка авторизации
  static bool isAuthenticated() => _token != null;
  
  /// GET запрос
  static Future<Map<String, dynamic>> get(String endpoint, {Map<String, String>? params}) async {
    final uri = Uri.parse('$_baseUrl$endpoint').replace(queryParameters: params);
    final response = await http.get(
      uri,
      headers: await _getHeaders(),
    ).timeout(const Duration(seconds: 30));
    
    return _handleResponse(response);
  }
  
  /// POST запрос
  static Future<Map<String, dynamic>> post(String endpoint, dynamic data) async {
    final response = await http.post(
      Uri.parse('$_baseUrl$endpoint'),
      headers: await _getHeaders(),
      body: jsonEncode(data),
    ).timeout(const Duration(seconds: 30));
    
    return _handleResponse(response);
  }
  
  /// PUT запрос
  static Future<Map<String, dynamic>> put(String endpoint, dynamic data) async {
    final response = await http.put(
      Uri.parse('$_baseUrl$endpoint'),
      headers: await _getHeaders(),
      body: jsonEncode(data),
    ).timeout(const Duration(seconds: 30));
    
    return _handleResponse(response);
  }
  
  /// DELETE запрос
  static Future<Map<String, dynamic>> delete(String endpoint) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl$endpoint'),
      headers: await _getHeaders(),
    ).timeout(const Duration(seconds: 30));

    return _handleResponse(response);
  }

  /// Multipart запрос (загрузка файлов)
  static Future<Map<String, dynamic>> uploadMultipart(
    String endpoint, {
    required Map<String, String> fields,
    Map<String, List<String>>? files,
  }) async {
    final uri = Uri.parse('$_baseUrl$endpoint');
    final request = http.MultipartRequest('POST', uri);

    // Добавляем заголовок авторизации
    final token = _token ?? await getToken();
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    // Добавляем поля
    fields.forEach((key, value) {
      request.fields[key] = value;
    });

    // Добавляем файлы
    if (files != null) {
      for (final entry in files.entries) {
        final key = entry.key;
        final filePaths = entry.value;
        
        for (final filePath in filePaths) {
          final file = File(filePath);
          final fileLength = await file.length();
          final stream = http.ByteStream(file.openRead());
          final filename = filePath.split(Platform.pathSeparator).last;

          final multipartFile = http.MultipartFile(
            key,
            stream,
            fileLength,
            filename: filename,
            contentType: MediaType('image', 'jpeg'),
          );

          request.files.add(multipartFile);
        }
      }
    }

    // Отправка запроса
    final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamedResponse);

    return _handleResponse(response);
  }
  
  /// Получение заголовков
  static Future<Map<String, String>> _getHeaders() async {
    // Сначала пробуем токен из памяти (он актуальнее)
    String? token = _token;
    if (token == null) {
      token = await getToken();
    }
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }
  
  /// Обработка ответа
  static Map<String, dynamic> _handleResponse(http.Response response) {
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    } else if (response.statusCode == 401) {
      clearToken();
      throw ApiException('Сессия истёкла. Пожалуйста, войдите снова.', code: 'UNAUTHORIZED');
    } else if (response.statusCode == 403) {
      throw ApiException('Доступ запрещён', code: 'FORBIDDEN');
    } else if (response.statusCode == 404) {
      throw ApiException('Ресурс не найден', code: 'NOT_FOUND');
    } else {
      throw ApiException(
        data['detail'] ?? data['error'] ?? 'Произошла ошибка',
        code: data['code'] ?? 'ERROR',
      );
    }
  }
}

/// Исключение API
class ApiException implements Exception {
  final String message;
  final String? code;
  
  ApiException(this.message, {this.code});
  
  @override
  String toString() => 'ApiException: $message (code: $code)';
}
