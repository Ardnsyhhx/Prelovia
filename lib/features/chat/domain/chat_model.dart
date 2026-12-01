import 'package:flutter/foundation.dart';

import '../../product/domain/product_model.dart';

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    required this.isMe,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final bool isMe;
}

@immutable
class ChatThread {
  const ChatThread({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    required this.product,
    required this.lastMessage,
    required this.updatedAt,
    required this.messages,
  });

  final String id;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final ProductModel product;
  final String lastMessage;
  final DateTime updatedAt;
  final List<ChatMessage> messages;
}
