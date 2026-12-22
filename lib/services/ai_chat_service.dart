import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AiChatService {
  static const String _aiStudioBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  // Prioritas: --dart-define (jika ada), lalu fallback ke key yang diberikan.
  static const String _geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _vertexApiKey = String.fromEnvironment(
    'VERTEX_API_KEY',
    defaultValue: 'apikey',
  );

  static String _resolveApiKey() {
    final geminiKey = _geminiApiKey.trim();
    if (geminiKey.isNotEmpty) return geminiKey;
    return _vertexApiKey.trim();
  }

  static bool get isConfigured => _resolveApiKey().isNotEmpty;

  static Uri? _buildEndpointUri() {
    if (!isConfigured) return null;
    return Uri.parse(_aiStudioBaseUrl);
  }

  static Map<String, String> _buildHeaders() {
    return <String, String>{
      'Content-Type': 'application/json',
      'x-goog-api-key': _resolveApiKey(),
    };
  }

  static const int _timeoutSeconds = 12;

  static Future<String?> tryGetAiResponse(
    String userMessage, {
    required String userName,
    required String healthGoal,
    required int dailyCalorieTarget,
    required int dailyWaterTarget,
    required int dailyExerciseTarget,
  }) async {
    final uri = _buildEndpointUri();
    if (uri == null) {
      debugPrint(
        '[AiChat] API key belum diset. Gunakan --dart-define=GEMINI_API_KEY=... '
        'atau --dart-define=VERTEX_API_KEY=...',
      );
      return null;
    }

    try {
      final response = await http
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode({
              'systemInstruction': {
                'parts': [
                  {
                    'text': 'Kamu adalah VYRA, asisten AI kesehatan personal yang ramah. '
                        'Jawab pertanyaan tentang nutrisi, olahraga, tidur, dan gaya hidup sehat '
                        'dalam Bahasa Indonesia. Jawab singkat & praktis (2-3 kalimat). '
                        'Target harian: Kalori=$dailyCalorieTarget kkal, Air=$dailyWaterTarget gelas, Olahraga=$dailyExerciseTarget menit. '
                        'Tujuan kesehatan: $healthGoal.'
                  }
                ]
              },
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': 'Nama saya $userName. $userMessage'}
                  ]
                }
              ],
              'generationConfig': {
                'maxOutputTokens': 300,
                'temperature': 0.7,
                'thinkingConfig': {'thinkingBudget': 0},
              },
            }),
          )
          .timeout(const Duration(seconds: _timeoutSeconds));

      if (response.statusCode == 200) {
        return _extractTextFromResponse(response.body);
      } else {
        debugPrint(
          '[AiChat] API HTTP ${response.statusCode}: ${response.body}',
        );
      }
      return null;
    } on TimeoutException {
      debugPrint('[AiChat] API timeout, beralih ke asisten lokal.');
      return null;
    } catch (e) {
      debugPrint('[AiChat] Error API: $e');
      return null;
    }
  }

  static Future<String> getAiResponse(
    String userMessage, {
    required String userName,
    required String healthGoal,
    required int dailyCalorieTarget,
    required int dailyWaterTarget,
    required int dailyExerciseTarget,
  }) async {
    final remote = await tryGetAiResponse(
      userMessage,
      userName: userName,
      healthGoal: healthGoal,
      dailyCalorieTarget: dailyCalorieTarget,
      dailyWaterTarget: dailyWaterTarget,
      dailyExerciseTarget: dailyExerciseTarget,
    );
    if (remote != null && remote.isNotEmpty) {
      return remote;
    }
    return _buildLocalFallbackReply(
      userMessage,
      userName: userName,
      healthGoal: healthGoal,
      dailyCalorieTarget: dailyCalorieTarget,
      dailyWaterTarget: dailyWaterTarget,
      dailyExerciseTarget: dailyExerciseTarget,
    );
  }

  static String _buildLocalFallbackReply(
    String userMessage, {
    String userName = 'Sahabat',
    String healthGoal = 'Pola hidup sehat',
    int dailyCalorieTarget = 2000,
    int dailyWaterTarget = 8,
    int dailyExerciseTarget = 30,
  }) {
    final text = userMessage.toLowerCase();
    final firstName =
        userName.trim().isEmpty ? 'Sahabat' : userName.trim().split(' ').first;
    if (text.contains('makan') ||
        text.contains('kalori') ||
        text.contains('menu')) {
      return 'Hai $firstName, untuk target "$healthGoal", kebutuhan kalorimu sekitar '
          '$dailyCalorieTarget kkal/hari. Pilih menu tinggi protein, sayur, dan karbohidrat kompleks ya!';
    }
    if (text.contains('air') || text.contains('minum')) {
      return 'Target hidrasimu hari ini $dailyWaterTarget gelas air putih, $firstName. '
          'Minum secara berkala membantu metabolisme dan fokus sepanjang hari!';
    }
    if (text.contains('olahraga') || text.contains('latihan')) {
      return 'Target olahragamu hari ini $dailyExerciseTarget menit, $firstName. '
          'Kamu bisa pilih latihan di tab Olahraga sesuai tujuan "$healthGoal".';
    }
    if (text.contains('tidur')) {
      return 'Tidur berkualitas 7–8 jam sangat penting untuk pemulihan tubuh, $firstName. '
          'Usahakan jauhkan layar 30 menit sebelum jam tidur.';
    }
    return 'Halo $firstName! Untuk target "$healthGoal", jaga asupan $dailyCalorieTarget kkal, '
        '$dailyWaterTarget gelas air, dan $dailyExerciseTarget menit olahraga hari ini.';
  }

  static Future<String> getHealthRecommendation({
    required double bmi,
    required String gender,
    required int age,
    required String activityLevel,
  }) async {
    final uri = _buildEndpointUri();
    if (uri == null) {
      return 'Rekomendasi lokal: Jaga pola makan seimbang, olahraga 150 menit/minggu, tidur 7–8 jam.';
    }
    try {
      final response = await http
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode({
              'systemInstruction': {
                'parts': [
                  {
                    'text': 'Kamu adalah VYRA, asisten AI kesehatan personal. '
                        'Berikan rekomendasi kesehatan singkat & praktis (2-3 kalimat) '
                        'dalam Bahasa Indonesia berdasarkan profil pengguna.'
                  }
                ]
              },
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {
                      'text':
                          'Profil saya: BMI=${bmi.toStringAsFixed(1)}, Gender=$gender, '
                              'Umur=$age tahun, Aktivitas=$activityLevel. '
                              'Berikan rekomendasi pola makan dan olahraga harian.'
                    }
                  ]
                }
              ],
              'generationConfig': {
                'maxOutputTokens': 240,
                'temperature': 0.7,
                'thinkingConfig': {'thinkingBudget': 0},
              },
            }),
          )
          .timeout(const Duration(seconds: _timeoutSeconds));

      if (response.statusCode == 200) {
        final text = _extractTextFromResponse(response.body);
        if (text != null && text.isNotEmpty) {
          return text;
        }
      } else {
        debugPrint(
          '[AiChat] Recommendation HTTP ${response.statusCode}: ${response.body}',
        );
      }
      throw Exception('Failed to get recommendation: ${response.statusCode}');
    } catch (e) {
      debugPrint('[AiChat] Error recommendation: $e');
      return 'Rekomendasi lokal: Jaga pola makan seimbang, olahraga 150 menit/minggu, tidur 7–8 jam.';
    }
  }

  static String? _extractTextFromResponse(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) return null;
    final content = candidates[0]['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) return null;
    final text = parts[0]['text'] as String?;
    return (text != null && text.trim().isNotEmpty) ? text.trim() : null;
  }
}
