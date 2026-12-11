import 'package:e_commerce_app/data/datasources/chatbot_service.dart';
import 'package:e_commerce_app/domain/entities/chat_message.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'chatbot_state.dart';

class ChatbotCubit extends Cubit<ChatbotState> {
  ChatbotCubit({ChatbotService? chatbotService})
    : _chatbotService = chatbotService ?? ChatbotService(),
      super(const ChatbotState());

  final ChatbotService _chatbotService;

  void initWelcome({required bool isArabic}) {
    if (state.messages.isNotEmpty) return;
    final welcome = ChatMessage(
      id: 'welcome',
      text: isArabic
          ? 'أهلاً بك! أنا مساعدك الذكي للتسوق 🛍️\nاسألني عن أي منتج، السعر، المقاسات، أو حالة طلبك.'
          : 'Welcome! I am your Smart Shopping Assistant 🛍️\nAsk me about products, prices, sizing, or your order status.',
      isUser: false,
      timestamp: DateTime.now(),
    );
    emit(state.copyWith(messages: [welcome]));
  }

  Future<void> sendMessage(String text, {required bool isArabic}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.isTyping) return;

    final userMsg = ChatMessage(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      text: trimmed,
      isUser: true,
      timestamp: DateTime.now(),
    );

    emit(
      state.copyWith(
        messages: [...state.messages, userMsg],
        isTyping: true,
      ),
    );

    final reply = await _chatbotService.respond(
      trimmed,
      isArabicLocale: isArabic,
    );

    if (isClosed) return;

    final botMsg = ChatMessage(
      id: 'b_${DateTime.now().millisecondsSinceEpoch}',
      text: reply.text,
      isUser: false,
      timestamp: DateTime.now(),
      products: reply.products,
      actionType: reply.actionType,
    );

    emit(
      state.copyWith(
        messages: [...state.messages, botMsg],
        isTyping: false,
      ),
    );
  }

  void clearChat({required bool isArabic}) {
    emit(const ChatbotState());
    initWelcome(isArabic: isArabic);
  }
}
