import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/assistant_config.dart';
import '../models/chat_message.dart';
import '../repositories/assistant_repository.dart';
import '../repositories/repository_exception.dart';

/// Talks to OpenRouter's chat completions API (ADR-002).
class OpenRouterAssistantRepository implements AssistantRepository {
  OpenRouterAssistantRepository({http.Client? client, this.apiKey = openRouterApiKey})
      : _client = client ?? http.Client();

  static const model = 'baidu/ernie-5.5-flash-preview:free';
  static final _endpoint = Uri.parse('https://openrouter.ai/api/v1/chat/completions');

  final http.Client _client;
  final String apiKey;

  @override
  Future<String> reply({required String instructions, required List<ChatMessage> messages}) async {
    if (apiKey.isEmpty) {
      throw const RepositoryException(
          'Asistan için API anahtarı tanımlı değil. Uygulamayı secrets.json ile başlat.');
    }
    final http.Response response;
    try {
      response = await _client
          .post(
            _endpoint,
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': model,
              'messages': [
                {'role': 'system', 'content': instructions},
                for (final m in messages) {'role': m.role.name, 'content': m.text},
              ],
              // Short thinking keeps answers quick; the thinking itself is not shown.
              'reasoning': {'effort': 'low', 'exclude': true},
            }),
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw const RepositoryException('Asistan zamanında yanıt vermedi. Tekrar dene.');
    } on http.ClientException {
      throw const RepositoryException('Asistana ulaşılamadı. İnternet bağlantını kontrol et.');
    }

    switch (response.statusCode) {
      case 200:
        break;
      case 401 || 403:
        throw const RepositoryException('Asistanın API anahtarı geçersiz.');
      case 429:
        throw const RepositoryException('Asistan şu an çok yoğun. Biraz sonra tekrar dene.');
      default:
        throw const RepositoryException('Asistan şu an yanıt veremiyor. Tekrar dene.');
    }
    final content = _content(response.bodyBytes);
    if (content == null || content.trim().isEmpty) {
      throw const RepositoryException('Asistan şu an yanıt veremiyor. Tekrar dene.');
    }
    return content.trim();
  }

  /// `choices[0].message.content`, or null when the body has none (OpenRouter
  /// can answer 200 with an error object).
  static String? _content(List<int> body) {
    try {
      final json = jsonDecode(utf8.decode(body)) as Map<String, dynamic>;
      final choices = json['choices'] as List?;
      if (choices == null || choices.isEmpty) return null;
      return ((choices.first as Map)['message'] as Map?)?['content'] as String?;
    } on FormatException {
      return null;
    }
  }
}
