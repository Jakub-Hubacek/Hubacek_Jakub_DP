import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api_client.dart';
import 'auth_state.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final bool isThinking;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    this.isThinking = false,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class ChatState {
  final List<ChatMessage> messages;
  final bool isOpen;

  const ChatState({
    this.messages = const [],
    this.isOpen = false,
  });

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isOpen,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isOpen: isOpen ?? this.isOpen,
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  final Ref _ref;

  ChatNotifier(this._ref) : super(const ChatState());

  int? activeDeviceArucoId;
  String? activeDeviceName;

  void setActiveDevice(int? arucoId, {String? deviceName}) {
    activeDeviceArucoId = arucoId;
    activeDeviceName = deviceName;
  }

  void toggleChat() {
    state = state.copyWith(isOpen: !state.isOpen);
  }

  void openChat() {
    state = state.copyWith(isOpen: true);
  }

  void closeChat() {
    state = state.copyWith(isOpen: false);
  }

  void sendMessage(String text, {String locale = 'sk'}) {
    if (text.trim().isEmpty) return;
    final userMessage = ChatMessage(text: text.trim(), isUser: true);
    final thinkingMsg = ChatMessage(
      text: locale == 'sk' ? 'Premýšľam…' : 'Thinking…',
      isUser: false,
      isThinking: true,
    );
    state = state.copyWith(messages: [...state.messages, userMessage, thinkingMsg]);
    _callBackend(text.trim(), locale);
  }

  Future<void> _callBackend(String message, String locale) async {
    final authState = _ref.read(authProvider);
    final token = authState.token;
    final user = authState.user;
    final client = ApiClient(token: token);
    try {
      final completedMessages = state.messages
          .where((m) => !m.isThinking)
          .toList();
      if (completedMessages.isNotEmpty) {
        completedMessages.removeLast();
      }
      final history = completedMessages
          .map((m) => <String, String>{
            'role': m.isUser ? 'user' : 'assistant',
            'content': m.text,
          })
          .toList();

      final response = await client.postToAssistant(
        '/chat',
        body: {
          'message': message,
          'language': locale,
          if (activeDeviceArucoId != null)
            'device_aruco_id': activeDeviceArucoId,
          if (activeDeviceName != null)
            'device_name': activeDeviceName,
          if (user != null)
            'user_name': user.fullName,
          if (user != null)
            'user_role': user.role,
          'history': history,
        },
        timeout: const Duration(seconds: 300),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _receiveResponse(data['reply']);
      } else {
        _receiveResponse(
          locale == 'sk'
              ? 'Chyba pri komunikácii so serverom.'
              : 'Error communicating with the server.',
        );
      }
    } catch (e) {
      _receiveResponse(
        locale == 'sk'
            ? 'Nepodarilo sa spojiť s asistentom.'
            : 'Could not connect to the assistant.',
      );
    }
  }

  void _receiveResponse(String text) {
    final updated = List<ChatMessage>.from(state.messages);
    if (updated.isNotEmpty && updated.last.isThinking) {
      updated[updated.length - 1] = ChatMessage(text: text, isUser: false);
    } else {
      updated.add(ChatMessage(text: text, isUser: false));
    }
    state = state.copyWith(messages: updated);
  }
}

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  return ChatNotifier(ref);
});
