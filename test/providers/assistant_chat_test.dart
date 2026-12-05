import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vetmatch/data/fake/fake_seed.dart';
import 'package:vetmatch/data/models/chat_message.dart';
import 'package:vetmatch/data/repositories/assistant_repository.dart';
import 'package:vetmatch/data/repositories/repository_exception.dart';
import 'package:vetmatch/providers/assistant_providers.dart';
import 'package:vetmatch/providers/fake_overrides.dart';
import 'package:vetmatch/providers/location_provider.dart';
import 'package:vetmatch/providers/repository_providers.dart';

class _Stub implements AssistantRepository {
  String? instructions;
  List<ChatMessage>? messages;
  bool fail = false;

  @override
  Future<String> reply({required String instructions, required List<ChatMessage> messages}) async {
    this.instructions = instructions;
    this.messages = messages;
    if (fail) throw const RepositoryException('Asistan şu an çok yoğun.');
    return 'Cevap';
  }
}

void main() {
  late ProviderContainer c;
  late _Stub stub;
  setUp(() async {
    stub = _Stub();
    c = ProviderContainer(overrides: [
      ...fakeOverrides(),
      assistantRepositoryProvider.overrideWithValue(stub),
      userPositionProvider.overrideWith((ref) async => (point: malatyaCenter, isFallback: true)),
    ]);
    await c.read(authRepositoryProvider).signIn(email: 'sahip1@vetmatch.test', password: fakePassword);
    c.listen(assistantChatProvider, (_, _) {});
  });
  tearDown(() => c.dispose());

  test("the question goes out with the owner's pets and the clinics", () async {
    await c.read(assistantChatProvider.notifier).send('  Pamuk hangi testleri eksik?  ');
    final state = c.read(assistantChatProvider);
    expect([for (final m in state.messages) m.text], ['Pamuk hangi testleri eksik?', 'Cevap']);
    expect(state.sending, isFalse);
    expect(stub.instructions, contains('Kullanıcı: Ayşe Yılmaz'));
    expect(stub.instructions, contains('- Pamuk (Kedi, Sfenks'));
    expect(stub.instructions, contains('- Zeytin (Kedi, Melez'));
    expect(stub.instructions, contains('Kayısı Veteriner Kliniği'));
    // Other owners' pets stay out.
    expect(stub.instructions, isNot(contains('Duman')));
  });

  test('a failure keeps the question and shows the message', () async {
    stub.fail = true;
    await c.read(assistantChatProvider.notifier).send('Merhaba');
    final state = c.read(assistantChatProvider);
    expect(state.messages.single.role, ChatRole.user);
    expect(state.error, 'Asistan şu an çok yoğun.');
  });
}
