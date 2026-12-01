import 'package:cloud_firestore/cloud_firestore.dart';

import '../../product/domain/product_model.dart';
import '../domain/chat_model.dart';

class FirebaseChatRepository {
  FirebaseChatRepository._({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static final FirebaseChatRepository instance = FirebaseChatRepository._();

  final FirebaseFirestore _firestore;

  Future<ChatThread> getOrCreateChatThread({
    required String buyerId,
    required String buyerName,
    required String sellerId,
    required String sellerName,
    required ProductModel product,
  }) async {
    final chatId = '${buyerId}_${sellerId}_${product.id}';
    final ref = _firestore.collection('chats').doc(chatId);
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      await ref.set({
        'chatId': chatId,
        'participants': [buyerId, sellerId],
        'buyerName': buyerName,
        'sellerName': sellerName,
        'productId': product.id,
        'productTitle': product.title,
        'productImage': product.imageUrls.isEmpty
            ? ''
            : product.imageUrls.first,
        'productPrice': product.price,
        'sellerId': sellerId,
        'buyerId': buyerId,
        'lastMessage': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    final data = snapshot.exists
        ? snapshot.data()!
        : await ref.get().then((value) => value.data()!);
    return _threadFromMap(data, fallbackProduct: product, id: chatId);
  }

  Stream<List<ChatThread>> watchUserChats(String uid) => _firestore
      .collection('chats')
      .where('participants', arrayContains: uid)
      .snapshots()
      .map((snapshot) {
        final threads = snapshot.docs
            .map((doc) => _threadFromMap(doc.data(), id: doc.id))
            .toList();
        threads.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        return threads;
      });

  Stream<List<ChatMessage>> watchMessages(
    String chatId,
    String currentUserId,
  ) => _firestore
      .collection('chats')
      .doc(chatId)
      .collection('messages')
      .orderBy('createdAt')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) {
              final data = doc.data();
              final senderId = data['senderId'] as String? ?? '';
              return ChatMessage(
                id: doc.id,
                senderId: senderId,
                text: data['text'] as String? ?? '',
                timestamp: _dateTimeFrom(data['createdAt']),
                isMe: senderId == currentUserId,
              );
            })
            .toList(growable: false),
      );

  Future<void> sendMessage(String chatId, String senderId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final chatRef = _firestore.collection('chats').doc(chatId);
    final messageRef = chatRef.collection('messages').doc();
    final batch = _firestore.batch();
    batch.set(messageRef, {
      'senderId': senderId,
      'text': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(chatRef, {
      'lastMessage': trimmed,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  ChatThread _threadFromMap(
    Map<String, dynamic> data, {
    ProductModel? fallbackProduct,
    required String id,
  }) {
    final sellerId =
        data['sellerId'] as String? ?? fallbackProduct?.sellerId ?? '';
    final buyerId = data['buyerId'] as String? ?? '';
    final buyerName = data['buyerName'] as String? ?? 'Pembeli';
    final sellerName =
        data['sellerName'] as String? ??
        fallbackProduct?.sellerName ??
        'Penjual';
    final image = data['productImage'] as String? ?? '';
    final product =
        fallbackProduct ??
        ProductModel(
          id: data['productId'] as String? ?? '',
          sellerId: sellerId,
          sellerName: sellerName,
          title: data['productTitle'] as String? ?? 'Produk Prelovia',
          description: '',
          price: (data['productPrice'] as num?)?.toInt() ?? 0,
          category: 'Fashion',
          condition: 'Good Condition',
          imageUrls: image.isEmpty ? const [] : [image],
          status: 'available',
        );
    return ChatThread(
      id: id,
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: sellerId,
      sellerName: sellerName,
      product: product,
      lastMessage: data['lastMessage'] as String? ?? '',
      updatedAt: _dateTimeFrom(data['updatedAt']),
      messages: const [],
    );
  }

  DateTime _dateTimeFrom(Object? value) => switch (value) {
    Timestamp timestamp => timestamp.toDate(),
    DateTime dateTime => dateTime,
    _ => DateTime.now(),
  };
}
