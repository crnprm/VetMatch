import '../models/chat_message.dart';

abstract interface class AssistantRepository {
  /// The assistant's answer to the conversation [messages] (oldest first,
  /// ending with the user's question), following [instructions].
  /// Throws a [RepositoryException] with a Turkish message on failure.
  Future<String> reply({required String instructions, required List<ChatMessage> messages});
}
