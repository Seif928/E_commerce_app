part of 'chatbot_cubit.dart';

class ChatbotState {
  final List<ChatMessage> messages;
  final bool isTyping;

  const ChatbotState({
    this.messages = const [],
    this.isTyping = false,
  });

  ChatbotState copyWith({
    List<ChatMessage>? messages,
    bool? isTyping,
  }) {
    return ChatbotState(
      messages: messages ?? this.messages,
      isTyping: isTyping ?? this.isTyping,
    );
  }
}
