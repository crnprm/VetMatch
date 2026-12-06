import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/chat_message.dart';
import '../../providers/assistant_providers.dart';
import 'mrrbot_cat.dart';

/// Chat with MrrBot, the assistant. The cat over the message box peeks while
/// you write and lifts its head while it answers.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _text = TextEditingController();
  bool _headUp = false;
  Timer? _lower;

  @override
  void initState() {
    super.initState();
    // Turns the send button on and off.
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _lower?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _send([String? question]) {
    final text = question ?? _text.text;
    if (text.trim().isEmpty) return;
    ref.read(assistantChatProvider.notifier).send(text);
    if (question == null) _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chat = ref.watch(assistantChatProvider);
    // Head up while waiting, down again a moment after the answer.
    ref.listen(assistantChatProvider.select((s) => s.sending), (_, sending) {
      _lower?.cancel();
      if (sending) {
        setState(() => _headUp = true);
      } else {
        _lower = Timer(const Duration(milliseconds: 1500), () {
          if (mounted) setState(() => _headUp = false);
        });
      }
    });
    final empty = chat.messages.isEmpty && !chat.sending;
    final canSend = !chat.sending && _text.text.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'MrrBot',
                  style: theme.textTheme.titleLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton.icon(
                onPressed: chat.messages.isEmpty && chat.error == null
                    ? null
                    : ref.read(assistantChatProvider.notifier).clear,
                icon: const Icon(Icons.add),
                label: const Text('Yeni sohbet'),
              ),
            ],
          ),
        ),
        Expanded(
          child: empty
              ? _Welcome(onAsk: _send)
              : ListView(
                  // Newest at the bottom, and the list starts there.
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  children: [
                    if (chat.sending) const _Bubble(text: '• • •', mine: false),
                    for (final m in chat.messages.reversed)
                      _Bubble(text: m.text, mine: m.role == ChatRole.user),
                  ],
                ),
        ),
        if (chat.error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              chat.error!,
              textAlign: .center,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          // Head behind the box, paws in front of it.
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(left: 20, top: 0, child: PeekingCatHead(up: _headUp)),
              Padding(
                padding: const EdgeInsets.only(top: _catSpace),
                child: Row(
                  crossAxisAlignment: .end,
                  spacing: 8,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _text,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 500,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => canSend ? _send() : null,
                        decoration: InputDecoration(
                          hintText: "MrrBot'a sor…",
                          counterText: '',
                          filled: true,
                          // Opaque, so it hides the lower half of the head.
                          fillColor: theme.colorScheme.surface,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                      ),
                    ),
                    IconButton.filled(
                      tooltip: 'Gönder',
                      onPressed: canSend ? _send : null,
                      style: IconButton.styleFrom(minimumSize: const Size.square(52)),
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
              const Positioned(left: 24, top: _catSpace - 7, child: CatPaws()),
            ],
          ),
        ),
      ],
    );
  }

  /// Room above the box for the raised head.
  static const _catSpace = 62.0;
}

/// Shown while the chat is empty: a greeting and a ready question.
class _Welcome extends StatelessWidget {
  const _Welcome({required this.onAsk});

  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const MrrBotFace(size: 72),
            const SizedBox(height: 12),
            Text('Merhaba, ben MrrBot!', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Hayvanların, testlerin ve klinikler hakkında bana soru sorabilirsin.',
              textAlign: .center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            ActionChip(
              avatar: const Icon(Icons.location_on_outlined),
              label: const Text('Yakınımdaki veteriner'),
              onPressed: () => onAsk('Yakınımdaki veterinerler hangileri?'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.mine});

  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const round = Radius.circular(18);
    const corner = Radius.circular(4);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: mine ? colors.primary : colors.surfaceContainerHighest,
            borderRadius: BorderRadius.only(
              topLeft: round,
              topRight: round,
              bottomLeft: mine ? round : corner,
              bottomRight: mine ? corner : round,
            ),
          ),
          child: Text(
            text,
            style: TextStyle(color: mine ? colors.onPrimary : colors.onSurface),
          ),
        ),
      ),
    );
  }
}
