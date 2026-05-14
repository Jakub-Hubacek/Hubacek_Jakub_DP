import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../state/chat_state.dart';
import '../../../l10n/app_localizations.dart';

class ChatWidget extends ConsumerStatefulWidget {
  const ChatWidget({super.key});

  @override
  ConsumerState<ChatWidget> createState() => _ChatWidgetState();
}

class _ChatWidgetState extends ConsumerState<ChatWidget>
    with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  late final AnimationController _animController;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _scaleAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ref.listenManual(
      chatProvider.select((s) => s.messages.length),
      (_, __) => _scrollToBottom(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isOpen = ref.watch(chatProvider.select((s) => s.isOpen));
    final t = AppLocalizations.of(context)!;

    if (isOpen) {
      _animController.forward();
    } else {
      _animController.reverse();
    }

    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Stack(
      children: [
        if (isOpen)
          _ChatPositioned(
            bottomPadding: bottomPadding,
            child: ScaleTransition(
              scale: _scaleAnim,
              alignment: Alignment.bottomRight,
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.5,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                    ),
                    child: Column(
                      children: [
                        _buildHeader(context, t),
                        Expanded(
                          child: Consumer(
                            builder: (context, ref, _) {
                              final chatState = ref.watch(chatProvider);
                              return _buildMessages(context, chatState, t);
                            },
                          ),
                        ),
                        _buildInput(context, t),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          right: 16,
          bottom: 16 + bottomPadding,
          child: AnimatedOpacity(
            opacity: isOpen ? 1.0 : 0.5,
            duration: const Duration(milliseconds: 200),
            child: FloatingActionButton(
              onPressed: () => ref.read(chatProvider.notifier).toggleChat(),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  isOpen ? Icons.close : Icons.assistant,
                  key: ValueKey(isOpen),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, AppLocalizations t) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: cs.primary,
      ),
      child: Row(
        children: [
          Icon(Icons.assistant, color: cs.onPrimary, size: 22),
          const SizedBox(width: 10),
          Text(
            t.assistant,
            style: TextStyle(
              color: cs.onPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => ref.read(chatProvider.notifier).closeChat(),
            child: Icon(Icons.close, color: cs.onPrimary, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildMessages(
      BuildContext context, ChatState chatState, AppLocalizations t) {
    final messages = chatState.messages;

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: messages.isEmpty ? 1 : messages.length,
      itemBuilder: (context, index) {
        if (messages.isEmpty) {
          return _buildIntroBubble(context, t.plexoIntro);
        }
        return _buildBubble(context, messages[index]);
      },
    );
  }

  Widget _buildIntroBubble(BuildContext context, String text) {
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 260),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: MarkdownBody(
          data: text,
          selectable: true,
          shrinkWrap: true,
          styleSheet: MarkdownStyleSheet(
            p: TextStyle(color: cs.onSurface, fontSize: 14),
            strong: TextStyle(
              color: cs.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
            listBullet: TextStyle(color: cs.onSurface, fontSize: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildBubble(BuildContext context, ChatMessage msg) {
    final cs = Theme.of(context).colorScheme;
    final isUser = msg.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 260),
        decoration: BoxDecoration(
          color: isUser ? cs.primary : cs.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
        ),
        child: msg.isThinking
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: cs.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      msg.text,
                      style: TextStyle(
                        color: cs.onSurface.withValues(alpha: 0.7),
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              )
            : MarkdownBody(
                data: msg.text,
                selectable: true,
                shrinkWrap: true,
                styleSheet: MarkdownStyleSheet(
                  p: TextStyle(
                    color: isUser ? cs.onPrimary : cs.onSurface,
                    fontSize: 14,
                  ),
                  strong: TextStyle(
                    color: isUser ? cs.onPrimary : cs.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  em: TextStyle(
                    color: isUser ? cs.onPrimary : cs.onSurface,
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                  ),
                  listBullet: TextStyle(
                    color: isUser ? cs.onPrimary : cs.onSurface,
                    fontSize: 14,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildInput(BuildContext context, AppLocalizations t) {
    return _ChatInput(onSend: (text) {
      final locale = Localizations.localeOf(context).languageCode;
      ref.read(chatProvider.notifier).sendMessage(text, locale: locale);
      _scrollToBottom();
    }, hintText: t.assistantHint);
  }
}

// Samostatný widget – nerebuilduje sa pri zmene správ
class _ChatInput extends StatefulWidget {
  final void Function(String text) onSend;
  final String hintText;

  const _ChatInput({required this.onSend, required this.hintText});

  @override
  State<_ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends State<_ChatInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    widget.onSend(text);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: cs.outlineVariant, width: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _handleSend(),
              decoration: InputDecoration(
                hintText: widget.hintText,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: cs.surfaceContainerHighest,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 14),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            onPressed: _handleSend,
            icon: const Icon(Icons.send, size: 20),
            style: IconButton.styleFrom(
              padding: const EdgeInsets.all(10),
            ),
          ),
        ],
      ),
    );
  }
}

// Samostatný widget pre pozíciu chatu – rebuild pri zmene klávesnice neovplyvní _ChatInput
class _ChatPositioned extends StatelessWidget {
  final double bottomPadding;
  final Widget child;

  const _ChatPositioned({required this.bottomPadding, required this.child});

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final hasKeyboard = keyboardHeight > 0;
    if (kIsWeb) {
      final pageWidth = MediaQuery.of(context).size.width;
      return Positioned(
        right: 16,
        bottom: 80 + bottomPadding,
        width: pageWidth / 4,
        child: child,
      );
    }
    return Positioned(
      right: 16,
      left: 16,
      bottom: hasKeyboard ? keyboardHeight : 80 + bottomPadding,
      child: child,
    );
  }
}
