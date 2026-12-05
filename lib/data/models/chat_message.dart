enum ChatRole { user, assistant }

/// One message of the assistant chat. Kept in memory only, never stored.
class ChatMessage {
  const ChatMessage({required this.role, required this.text});

  final ChatRole role;
  final String text;
}
