import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class GeminiService {
  // Replace with your valid API key from Google AI Studio
  static const String _apiKey = 'AIzaSyDYltcmvJh08KlUd5TMUm2X2A2AwmtjhOE';
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent';

  static Future<String> generateDaySummary(String combinedReport) async {
    await Future.delayed(const Duration(seconds: 2));
    return 'Day summary generated based on: $combinedReport';
  }

  static Future<String> analyzeMeals({
    required String mealType,
    String? description,
    String? imagePath,
  }) async {
    if ((description == null || description.trim().isEmpty) &&
        (imagePath == null || imagePath.isEmpty)) {
      throw Exception('Please provide a meal description or an image.');
    }

    final String prompt = '''
You are a nutrition expert. Analyze the given food and write only one short paragraph with no line breaks, no markdown, no special characters. The paragraph must include in order: 1) clearly say if the food is overall healthy or unhealthy, 2) mention the 3 most harmful ingredients if any, 3) mention the 3 most beneficial ingredients, 4) list the exact nutrients and vitamins present, 5) say what important nutrients are missing that the body will still need after eating this meal. Keep the language very simple and clear. Meal type: $mealType. Description: ${description ?? "No description"}. If image provided, analyze it.
''';

    final List<Map<String, dynamic>> parts = [
      {'text': prompt}
    ];

    if (imagePath != null && imagePath.isNotEmpty) {
      final file = File(imagePath);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        parts.add({
          'inline_data': {
            'mime_type': _detectMimeType(imagePath),
            'data': base64Encode(bytes),
          }
        });
      }
    }

    final requestBody = {
      'contents': [
        {'parts': parts}
      ]
    };

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Gemini API error: ${response.statusCode} ${response.body}');
      }

      final Map<String, dynamic> data = json.decode(response.body);
      final rawText = _extractTextFromResponse(data);

      return rawText
          .replaceAll(RegExp(r'(\*|#|`|_|-){1,}'), '')
          .replaceAll('\n', ' ')
          .trim();
    } catch (e) {
      throw Exception('Failed to analyze meal: $e');
    }
  }

  static String _extractTextFromResponse(Map<String, dynamic> data) {
    try {
      return data['candidates'][0]['content']['parts'][0]['text'] ?? '';
    } catch (_) {
      return data.toString();
    }
  }

  static String _detectMimeType(String path) {
    final ext = path.toLowerCase();
    if (ext.endsWith('.png')) return 'image/png';
    if (ext.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
