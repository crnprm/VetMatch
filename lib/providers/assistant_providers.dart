import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../core/distance.dart';
import '../data/models/chat_message.dart';
import '../data/repositories/repository_exception.dart';
import '../features/assistant/assistant_context.dart';
import 'location_provider.dart';
import 'pet_providers.dart';
import 'repository_providers.dart';
import 'session_providers.dart';

/// The chat with the assistant. Lives in memory only and starts over when
/// another user signs in. Meant for owners; vets get no entry to it.
class AssistantChatState {
  const AssistantChatState({this.messages = const [], this.sending = false, this.error});

  /// Oldest first.
  final List<ChatMessage> messages;

  /// True while waiting for the assistant's answer.
  final bool sending;

  /// Turkish message for the last failed send; cleared by the next send.
  final String? error;
}

class AssistantChat extends Notifier<AssistantChatState> {
  /// Older messages are not sent, so long chats stay small and quick.
  static const _historyLimit = 20;

  @override
  AssistantChatState build() {
    ref.watch(authStateProvider);
    return const AssistantChatState();
  }

  Future<void> send(String text) async {
    final question = text.trim();
    if (question.isEmpty || state.sending) return;
    final messages = [...state.messages, ChatMessage(role: ChatRole.user, text: question)];
    state = AssistantChatState(messages: messages, sending: true);
    String? error;
    var answered = messages;
    try {
      final answer = await ref.read(assistantRepositoryProvider).reply(
            instructions: await _instructions(),
            messages: messages.length > _historyLimit
                ? messages.sublist(messages.length - _historyLimit)
                : messages,
          );
      answered = [...messages, ChatMessage(role: ChatRole.assistant, text: answer)];
    } on RepositoryException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Asistan şu an yanıt veremiyor. Tekrar dene.';
    }
    // Signed out (or someone else signed in) while waiting: drop the answer.
    if (!ref.mounted) return;
    state = AssistantChatState(messages: answered, error: error);
  }

  void clear() => state = const AssistantChatState();

  /// Built fresh for every question, so the answer sees the latest data.
  Future<String> _instructions() async {
    final user = await ref.get(currentUserProvider.future);
    final pets = await ref.get(myPetsProvider.future);
    final rules = await ref.get(breedRulesProvider.future);
    final clinics = await ref.get(clinicsProvider.future);
    final position = await ref.get(userPositionProvider.future);
    final records = [
      for (final p in pets) ...await ref.get(petRecordsProvider(p.id).future),
    ];
    return assistantInstructions(
      ownerName: user?.name ?? '',
      pets: pets,
      rules: rules,
      records: records,
      clinics: clinicsByDistance(clinics, position.point),
      locationIsFallback: position.isFallback,
      now: DateTime.now(),
    );
  }
}

/// Reads a provider's value once. A plain `ref.read` does not count as a
/// listener, and a provider nobody listens to is paused, so its stream would
/// never deliver.
extension on Ref {
  Future<T> get<T>(ProviderListenable<Future<T>> provider) async {
    final sub = listen(provider, (_, _) {});
    try {
      return await sub.read();
    } finally {
      sub.close();
    }
  }
}

final assistantChatProvider =
    NotifierProvider<AssistantChat, AssistantChatState>(AssistantChat.new);
