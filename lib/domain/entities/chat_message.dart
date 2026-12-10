import 'package:e_commerce_app/domain/entities/product.dart';

enum ChatActionType {
  none,
  openCart,
}

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final List<Product> products;
  final ChatActionType actionType;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.products = const [],
    this.actionType = ChatActionType.none,
  });
}
