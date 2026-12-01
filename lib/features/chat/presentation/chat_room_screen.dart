import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/adaptive_product_image.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/glass_alert.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../../product/domain/product_model.dart';
import '../data/firebase_chat_repository.dart';
import '../domain/chat_model.dart';

class ChatRoomScreen extends StatefulWidget {
  const ChatRoomScreen({
    super.key,
    required this.product,
    required this.sellerName,
    required this.chatId,
  });

  final ProductModel product;
  final String sellerName;
  final String chatId;

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToLatest(jump: true),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToLatest({bool jump = false}) {
    if (!_scrollController.hasClients) return;
    final end = _scrollController.position.maxScrollExtent;
    if (jump) {
      _scrollController.jumpTo(end);
    } else {
      _scrollController.animateTo(
        end,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _messageController.clear();
    try {
      await FirebaseChatRepository.instance.sendMessage(
        widget.chatId,
        uid,
        text,
      );
    } catch (error) {
      if (mounted) {
        GlassAlert.show(
          context,
          title: 'Pesan gagal dikirim',
          message: '$error',
          type: GlassAlertType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SkyMeshBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                child: GlassContainer(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  borderRadius: 999,
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Kembali ke daftar chat',
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.primaryStrong,
                        ),
                      ),
                      CircleAvatar(
                        radius: 19,
                        backgroundColor: AppColors.primarySoft,
                        child: Text(
                          _initials(widget.sellerName),
                          style: const TextStyle(
                            color: AppColors.primaryStrong,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.sellerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 7,
                                  color: AppColors.success,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'Percakapan Prelovia',
                                  style: TextStyle(
                                    color: AppColors.primaryStrong,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Info produk',
                        onPressed: () {},
                        icon: const Icon(
                          Icons.more_horiz_rounded,
                          color: AppColors.primaryStrong,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                child: GlassContainer(
                  padding: const EdgeInsets.all(10),
                  borderRadius: 14,
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: widget.product.imageUrls.isEmpty
                              ? const _ProductImageFallback()
                              : AdaptiveProductImage(
                                  source: widget.product.imageUrls.first,
                                  errorWidget: const _ProductImageFallback(),
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Sedang membahas',
                              style: TextStyle(
                                color: AppColors.primaryStrong,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              widget.product.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatRupiah(widget.product.price),
                        style: const TextStyle(
                          color: AppColors.primaryStrong,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: uid == null
                    ? const Center(
                        child: Text('Silakan login untuk melihat pesan.'),
                      )
                    : StreamBuilder<List<ChatMessage>>(
                        stream: FirebaseChatRepository.instance.watchMessages(
                          widget.chatId,
                          uid,
                        ),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return Center(
                              child: Text(
                                'Pesan gagal dimuat: ${snapshot.error}',
                              ),
                            );
                          }
                          if (!snapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          final messages = snapshot.data!;
                          WidgetsBinding.instance.addPostFrameCallback(
                            (_) => _scrollToLatest(),
                          );
                          return messages.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Mulai percakapan dengan penjual.',
                                    style: TextStyle(
                                      color: AppColors.primaryStrong,
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  controller: _scrollController,
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    12,
                                    16,
                                    14,
                                  ),
                                  itemCount: messages.length,
                                  itemBuilder: (context, index) =>
                                      _MessageBubble(message: messages[index]),
                                );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                child: GlassContainer(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  borderRadius: 999,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          textCapitalization: TextCapitalization.sentences,
                          minLines: 1,
                          maxLines: 4,
                          onSubmitted: (_) => _sendMessage(),
                          decoration: const InputDecoration(
                            hintText: 'Tulis pesan...',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      IconButton.filled(
                        tooltip: 'Kirim pesan',
                        onPressed: _sendMessage,
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primaryStrong,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.send_rounded, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final outgoing = message.isMe;
    final time =
        '${message.timestamp.hour.toString().padLeft(2, '0')}:${message.timestamp.minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(13, 10, 13, 7),
        decoration: BoxDecoration(
          color: outgoing
              ? AppColors.primaryStrong
              : Colors.white.withValues(alpha: 0.86),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(outgoing ? 16 : 4),
            bottomRight: Radius.circular(outgoing ? 4 : 16),
          ),
          border: outgoing ? null : Border.all(color: Colors.white, width: 1),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryStrong.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                message.text,
                style: TextStyle(
                  color: outgoing ? Colors.white : AppColors.text,
                  height: 1.4,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              time,
              style: TextStyle(
                color: outgoing ? Colors.white70 : AppColors.primaryStrong,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductImageFallback extends StatelessWidget {
  const _ProductImageFallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.surface,
    child: Center(
      child: Icon(Icons.checkroom_rounded, color: AppColors.primaryStrong),
    ),
  );
}

String _initials(String name) {
  final pieces = name.trim().split(RegExp(r'\s+'));
  if (pieces.length < 2) return pieces.first.characters.first.toUpperCase();
  return '${pieces.first.characters.first}${pieces.last.characters.first}'
      .toUpperCase();
}

String _formatRupiah(int amount) =>
    'Rp ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
