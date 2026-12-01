import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/adaptive_product_image.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../data/firebase_chat_repository.dart';
import '../domain/chat_model.dart';
import 'chat_room_screen.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesan'),
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.text,
      ),
      extendBodyBehindAppBar: true,
      body: SkyMeshBackground(
        child: SafeArea(
          child: uid == null
              ? const Center(child: Text('Silakan login untuk melihat pesan.'))
              : StreamBuilder<List<ChatThread>>(
                  stream: FirebaseChatRepository.instance.watchUserChats(uid),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text('Pesan gagal dimuat: ${snapshot.error}'),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final sorted = snapshot.data!;
                    if (sorted.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(28),
                          child: Text(
                            'Belum ada percakapan. Mulai chat dari halaman detail produk.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.primaryStrong),
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(18, 82, 18, 24),
                      itemCount: sorted.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final thread = sorted[index];
                        final otherName = uid == thread.sellerId
                            ? thread.buyerName
                            : thread.sellerName;
                        return Material(
                          color: Colors.white.withValues(alpha: 0.84),
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ChatRoomScreen(
                                  product: thread.product,
                                  sellerName: otherName,
                                  chatId: thread.id,
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: SizedBox(
                                      width: 58,
                                      height: 58,
                                      child: thread.product.imageUrls.isEmpty
                                          ? const _ChatImageFallback()
                                          : AdaptiveProductImage(
                                              source: thread
                                                  .product
                                                  .imageUrls
                                                  .first,
                                              errorWidget:
                                                  const _ChatImageFallback(),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                otherName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              _formatThreadTime(
                                                thread.updatedAt,
                                              ),
                                              style: const TextStyle(
                                                color: AppColors.primaryStrong,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          thread.product.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.primaryStrong,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          thread.lastMessage,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.text,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppColors.primaryStrong,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _ChatImageFallback extends StatelessWidget {
  const _ChatImageFallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.surface,
    child: Center(
      child: Icon(Icons.image_outlined, color: AppColors.primaryStrong),
    ),
  );
}

String _formatThreadTime(DateTime time) {
  final now = DateTime.now();
  final sameDay =
      now.year == time.year && now.month == time.month && now.day == time.day;
  if (!sameDay) return '${time.day}/${time.month}';
  return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}
