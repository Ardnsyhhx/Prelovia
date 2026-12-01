import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/adaptive_product_image.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/glass_alert.dart';
import '../../../core/widgets/glass_pill_button.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../../cart_checkout/data/firebase_cart_repository.dart';
import '../../cart_checkout/presentation/checkout_screen.dart';
import '../../chat/presentation/chat_room_screen.dart';
import '../../auth/data/firebase_auth_repository.dart';
import '../../chat/data/firebase_chat_repository.dart';
import '../../product/domain/product_model.dart';
import '../../seller/presentation/manage_product_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.product});

  final ProductModel product;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final PageController _pageController;
  int _activeImage = 0;
  bool _isFavorite = false;

  List<String> get _images => widget.product.imageUrls;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final galleryHeight = (MediaQuery.sizeOf(context).height * 0.43)
        .clamp(300.0, 440.0)
        .toDouble();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SkyMeshBackground(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildGallery(galleryHeight)),
            SliverToBoxAdapter(child: _buildThumbnails()),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 36),
              sliver: SliverToBoxAdapter(child: _buildProductInfo(product)),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildActionBar(),
    );
  }

  Widget _buildGallery(double height) {
    final photoCount = _images.isEmpty ? 1 : _images.length;
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: photoCount,
            onPageChanged: (index) => setState(() => _activeImage = index),
            itemBuilder: (context, index) => _images.isEmpty
                ? const _PhotoFallback()
                : AdaptiveProductImage(
                    source: _images[index],
                    errorWidget: const _PhotoFallback(),
                    placeholder: const _PhotoFallback(loading: true),
                  ),
          ),
          Positioned(
            left: 18,
            top: MediaQuery.paddingOf(context).top + 12,
            child: _RoundGlassButton(
              icon: Icons.arrow_back_rounded,
              label: 'Kembali',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          Positioned(
            right: 18,
            top: MediaQuery.paddingOf(context).top + 12,
            child: Row(
              children: [
                _RoundGlassButton(
                  icon: Icons.share_outlined,
                  label: 'Bagikan produk',
                  onPressed: () => GlassAlert.show(
                    context,
                    title: 'Bagikan produk',
                    message: 'Tautan produk siap dibagikan.',
                    type: GlassAlertType.info,
                  ),
                ),
                const SizedBox(width: 10),
                _RoundGlassButton(
                  icon: _isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  label: _isFavorite
                      ? 'Hapus dari favorit'
                      : 'Simpan ke favorit',
                  iconColor: _isFavorite
                      ? AppColors.danger
                      : AppColors.primaryStrong,
                  onPressed: () => setState(() => _isFavorite = !_isFavorite),
                ),
              ],
            ),
          ),
          Positioned(
            right: 20,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.text.withValues(alpha: 0.74),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${_activeImage + 1}/$photoCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThumbnails() {
    final urls = _images.isEmpty
        ? const <String?>[null]
        : _images.cast<String?>();
    return SizedBox(
      height: 80,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final selected = index == _activeImage;
          return InkWell(
            onTap: () {
              _pageController.animateToPage(
                index,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
              );
              setState(() => _activeImage = index);
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 58,
              height: 58,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected ? AppColors.primaryStrong : Colors.white,
                  width: selected ? 2 : 1,
                ),
              ),
              child: urls[index] == null
                  ? const _PhotoFallback()
                  : AdaptiveProductImage(
                      source: urls[index]!,
                      errorWidget: const _PhotoFallback(),
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductInfo(ProductModel product) {
    final isAvailable = product.status == 'available';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _InfoBadge(
              label: product.category,
              background: AppColors.primarySoft,
              foreground: AppColors.primaryStrong,
            ),
            _InfoBadge(
              label: product.condition,
              background: AppColors.success.withValues(alpha: 0.14),
              foreground: AppColors.success,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          product.title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppColors.text,
            fontSize: 28,
            height: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          formatRupiah(product.price),
          style: const TextStyle(
            color: AppColors.primaryStrong,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 20),
        GlassContainer(
          padding: const EdgeInsets.all(14),
          borderRadius: 16,
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primarySoft,
                child: Text(
                  _initials(product.sellerName),
                  style: const TextStyle(
                    color: AppColors.primaryStrong,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.sellerName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    const Row(
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Penjual Terverifikasi Prelovia',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.primaryStrong,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 8,
                    color: isAvailable ? AppColors.success : AppColors.danger,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isAvailable ? 'Tersedia' : 'Terjual',
                    style: TextStyle(
                      color: isAvailable ? AppColors.success : AppColors.danger,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Deskripsi Barang',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.primaryStrong.withValues(alpha: 0.08),
            ),
          ),
          child: Text(
            product.description,
            style: const TextStyle(
              color: AppColors.text,
              height: 1.6,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _buildActionBar() {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (currentUid != null && currentUid == widget.product.sellerId) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          child: GlassContainer(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            borderRadius: 22,
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          color: AppColors.primarySoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.storefront_outlined,
                          color: AppColors.primaryStrong,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Pratinjau Produkmu',
                              style: TextStyle(
                                color: AppColors.text,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Tidak dapat dibeli sendiri',
                              style: TextStyle(
                                color: AppColors.primaryStrong,
                                fontSize: 9,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 146,
                  child: GlassPillButton(
                    label: 'Edit Produk',
                    leadingIcon: Icons.edit_outlined,
                    labelFontSize: 12,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ManageProductScreen(
                          existingProduct: widget.product,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
        child: GlassContainer(
          padding: const EdgeInsets.all(9),
          borderRadius: 999,
          child: Row(
            children: [
              _BottomIconAction(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Chat',
                onPressed: _openChat,
              ),
              const SizedBox(width: 8),
              Expanded(child: _cartButton()),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: GlassPillButton(
                  label: 'Beli Sekarang',
                  onPressed: _openCheckout,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cartButton() {
    return SizedBox(
      height: 54,
      child: Material(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: _addToCart,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white, width: 1.2),
            ),
            child: const Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_shopping_cart_rounded,
                    size: 16,
                    color: AppColors.primaryStrong,
                  ),
                  SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Keranjang',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.primaryStrong,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addToCart() async {
    try {
      final added = await FirebaseCartRepository.instance.addToCart(
        widget.product,
      );
      if (!mounted) return;
      GlassAlert.show(
        context,
        title: added ? 'Ditambahkan ke keranjang' : 'Barang sudah tersimpan',
        message: added
            ? 'Produk ini siap dibeli kapan saja.'
            : 'Produk ini sudah ada di keranjangmu.',
        type: added ? GlassAlertType.success : GlassAlertType.info,
      );
    } catch (error) {
      if (!mounted) return;
      GlassAlert.show(
        context,
        title: 'Keranjang tidak dapat diperbarui',
        message: '$error',
        type: GlassAlertType.error,
      );
    }
  }

  Future<void> _openChat() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final profile = await FirebaseAuthRepository.instance.getUserProfile(
        user.uid,
      );
      final buyerName = (profile['name'] as String?)?.trim();
      final thread = await FirebaseChatRepository.instance
          .getOrCreateChatThread(
            buyerId: user.uid,
            buyerName: (buyerName?.isNotEmpty ?? false)
                ? buyerName!
                : user.displayName ?? user.email ?? 'Pembeli',
            sellerId: widget.product.sellerId,
            sellerName: widget.product.sellerName,
            product: widget.product,
          );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatRoomScreen(
            product: widget.product,
            sellerName: widget.product.sellerName,
            chatId: thread.id,
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        GlassAlert.show(
          context,
          title: 'Chat tidak dapat dibuka',
          message: '$error',
          type: GlassAlertType.error,
        );
      }
    }
  }

  void _openCheckout() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CheckoutScreen(items: [widget.product]),
      ),
    );
  }

  String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length == 1) return words.first.characters.first.toUpperCase();
    return '${words.first.characters.first}${words.last.characters.first}'
        .toUpperCase();
  }
}

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({
    required this.label,
    required this.background,
    required this.foreground,
  });
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      softWrap: true,
      maxLines: 2,
      style: TextStyle(
        color: foreground,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _RoundGlassButton extends StatelessWidget {
  const _RoundGlassButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.iconColor = AppColors.primaryStrong,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => GlassContainer(
    width: 44,
    height: 44,
    padding: EdgeInsets.zero,
    borderRadius: 999,
    alignment: Alignment.center,
    child: IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: Icon(icon, size: 19, color: iconColor),
    ),
  );
}

class _BottomIconAction extends StatelessWidget {
  const _BottomIconAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 54,
    height: 54,
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: AppColors.primaryStrong),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.primaryStrong,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback({this.loading = false});
  final bool loading;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.surface,
    child: Center(
      child: loading
          ? const CircularProgressIndicator(
              color: AppColors.primary,
              strokeWidth: 2,
            )
          : const Icon(
              Icons.image_not_supported_outlined,
              size: 42,
              color: AppColors.primaryStrong,
            ),
    ),
  );
}

String formatRupiah(int amount) =>
    'Rp ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
