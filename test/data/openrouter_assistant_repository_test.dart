import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vetmatch/data/models/chat_message.dart';
import 'package:vetmatch/data/openrouter/openrouter_assistant_repository.dart';
import 'package:vetmatch/data/repositories/repository_exception.dart';

void main() {
  const question = [ChatMessage(role: ChatRole.user, text: 'Pamuk hangi testleri eksik?')];

  test('sends the instructions and chat, reads the Turkish answer', () async {
    late Map<String, dynamic> sent;
    final repo = OpenRouterAssistantRepository(
      apiKey: 'k',
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer k');
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        // No charset in the header: the body must still be read as UTF-8.
        return http.Response.bytes(
          utf8.encode(jsonEncode({
            'choices': [
              {'message': {'role': 'assistant', 'content': ' Ekokardiyografi eksik. '}},
            ],
          })),
          200,
        );
      }),
    );
    final answer = await repo.reply(instructions: 'Kurallar', messages: question);
    expect(answer, 'Ekokardiyografi eksik.');
    expect(sent['model'], OpenRouterAssistantRepository.model);
    expect(sent['messages'], [
      {'role': 'system', 'content': 'Kurallar'},
      {'role': 'user', 'content': 'Pamuk hangi testleri eksik?'},
    ]);
  });

  test('a rate limit becomes a Turkish message', () async {
    final repo = OpenRouterAssistantRepository(
      apiKey: 'k',
      client: MockClient((_) async => http.Response('{}', 429)),
    );
    expect(
      () => repo.reply(instructions: '', messages: question),
      throwsA(isA<RepositoryException>()
          .having((e) => e.message, 'message', contains('yoğun'))),
    );
  });

  test('without a key nothing is sent', () async {
    var called = false;
    final repo = OpenRouterAssistantRepository(
      apiKey: '',
      client: MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      }),
    );
    await expectLater(
      () => repo.reply(instructions: '', messages: question),
      throwsA(isA<RepositoryException>()),
    );
    expect(called, isFalse);
  });
}
