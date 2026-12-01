import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/constants/product_constants.dart';
import '../../../core/widgets/adaptive_product_image.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/glass_alert.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../../cart_checkout/data/firebase_cart_repository.dart';
import '../../chat/presentation/chat_list_screen.dart';
import '../../auth/data/firebase_auth_repository.dart';
import '../../product/data/firebase_product_repository.dart';
import '../../product/domain/product_model.dart';
import '../../product/presentation/product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onSellTap});

  final VoidCallback? onSellTap;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _categories = ProductConstants.homeCategories;

  final _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'Semua';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ProductModel> _filteredProducts(List<ProductModel> catalog) {
    final query = _query.trim().toLowerCase();
    return catalog.where((product) {
      final matchesCategory =
          _selectedCategory == 'Semua' || product.category == _selectedCategory;
      final matchesQuery =
          query.isEmpty || product.title.toLowerCase().contains(query);
      return product.status == 'available' && matchesCategory && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SkyMeshBackground(
        child: SafeArea(
          child: StreamBuilder<List<ProductModel>>(
            stream: FirebaseProductRepository.instance.watchAvailableProducts(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Produk gagal dimuat: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primaryStrong,
                  ),
                );
              }
              final catalog = snapshot.data!;
              final products = _filteredProducts(catalog);
              final viewportWidth = MediaQuery.sizeOf(context).width;
              final cardAspectRatio = viewportWidth < 360
                  ? 0.48
                  : viewportWidth < 400
                  ? 0.55
                  : 0.61;
              return CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeader(context),
                          const SizedBox(height: 20),
                          _buildSearchBar(),
                          const SizedBox(height: 18),
                          _buildHeroBanner(context),
                          const SizedBox(height: 24),
                          _buildSectionHeading(
                            'Jelajahi kategori',
                            'Lihat semua',
                          ),
                          const SizedBox(height: 12),
                          _buildCategoryList(),
                          const SizedBox(height: 24),
                          _buildSectionHeading(
                            _query.isEmpty && _selectedCategory == 'Semua'
                                ? 'Pilihan preloved'
                                : 'Hasil pencarian',
                            '${products.length} barang',
                          ),
                          const SizedBox(height: 4),
                        ],
                      ),
                    ),
                  ),
                  if (products.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildEmptyState(),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 150),
                      sliver: SliverGrid(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _ProductCard(
                            product: products[index],
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ProductDetailScreen(
                                  product: products[index],
                                ),
                              ),
                            ),
                          ),
                          childCount: products.length,
                        ),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: cardAspectRatio,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final profileStream = user == null
        ? null
        : FirebaseAuthRepository.instance.watchUserProfile(user.uid);
    return StreamBuilder<Map<String, dynamic>>(
      stream: profileStream,
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data ?? const <String, dynamic>{};
        final displayName =
            profile['name'] as String? ?? user?.displayName ?? 'Prelovers';
        final photoUrl = profile['photoUrl'] as String? ?? user?.photoURL ?? '';
        return Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.78),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryStrong.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ClipOval(
                child: photoUrl.isNotEmpty
                    ? Image.network(
                        photoUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.person_rounded,
                          color: AppColors.primaryStrong,
                        ),
                      )
                    : const Icon(
                        Icons.person_rounded,
                        color: AppColors.primaryStrong,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${displayName.split(' ').first}!',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Temukan barang preloved berkualitas',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.primaryStrong,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GlassContainer(
              width: 46,
              height: 46,
              padding: EdgeInsets.zero,
              borderRadius: 16,
              alignment: Alignment.center,
              child: IconButton(
                tooltip: 'Chat dan pesan',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ChatListScreen(),
                  ),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
                color: AppColors.primaryStrong,
              ),
            ),
            const SizedBox(width: 10),
            PositionedBadgeButton(onPressed: () {}),
          ],
        );
      },
    );
  }

  Widget _buildSearchBar() {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      borderRadius: 999,
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: AppColors.primaryStrong),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              style: const TextStyle(fontSize: 14, color: AppColors.text),
              decoration: const InputDecoration(
                hintText: 'Cari barang preloved...',
                hintStyle: TextStyle(
                  color: AppColors.primaryStrong,
                  fontSize: 13,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
          if (_query.isNotEmpty)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Hapus pencarian',
              onPressed: () {
                _searchController.clear();
                setState(() => _query = '');
              },
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(BuildContext context) {
    return GlassContainer(
      padding: EdgeInsets.zero,
      borderRadius: 20,
      child: Container(
        height: 164,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryStrong],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -16,
              top: -26,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 24,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 22,
              bottom: 20,
              child: Icon(
                Icons.checkroom_rounded,
                size: 70,
                color: Colors.white.withValues(alpha: 0.22),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 130, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CIRCULAR STYLE · PRELOVIA',
                    style: TextStyle(
                      color: AppColors.primarySoft,
                      fontSize: 9,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Expanded(
                    child: Text(
                      'Beri Nyawa Kedua untuk Barang Favoritmu',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 34,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryStrong,
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed:
                          widget.onSellTap ??
                          () => GlassAlert.show(
                            context,
                            title: 'Mulai berjualan',
                            message: 'Buka tab Jual dari navigasi utama.',
                            type: GlassAlertType.info,
                          ),
                      child: const Text('Mulai Jual'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeading(String title, String trailing) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        Text(
          trailing,
          style: const TextStyle(
            color: AppColors.primaryStrong,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryList() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final selected = category == _selectedCategory;
          return Material(
            color: selected ? AppColors.primaryStrong : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => setState(() => _selectedCategory = category),
              child: Ink(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primaryStrong
                      : Colors.white.withValues(alpha: 0.58),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.28)
                        : Colors.white,
                  ),
                ),
                child: Text(
                  category,
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.primaryStrong,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(30, 24, 30, 150),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 54,
              color: AppColors.primaryStrong,
            ),
            const SizedBox(height: 12),
            const Text(
              'Belum ada barang yang cocok',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Coba kata kunci atau kategori lain untuk menemukan harta karun berikutnya.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.primaryStrong,
                height: 1.45,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _query = '';
                  _selectedCategory = 'Semua';
                });
              },
              child: const Text('Reset pencarian'),
            ),
          ],
        ),
      ),
    );
  }
}

class PositionedBadgeButton extends StatelessWidget {
  const PositionedBadgeButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      width: 46,
      height: 46,
      padding: EdgeInsets.zero,
      borderRadius: 16,
      alignment: Alignment.center,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: onPressed,
            icon: const Icon(Icons.notifications_none_rounded, size: 21),
            color: AppColors.primaryStrong,
          ),
          Positioned(
            top: 8,
            right: 9,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.danger,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatefulWidget {
  const _ProductCard({required this.product, required this.onTap});

  final ProductModel product;
  final VoidCallback onTap;

  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> {
  bool _addingToCart = false;

  Future<void> _addToCart() async {
    setState(() => _addingToCart = true);
    try {
      final added = await FirebaseCartRepository.instance.addToCart(
        widget.product,
      );
      if (!mounted) return;
      GlassAlert.show(
        context,
        title: added ? 'Ditambahkan ke keranjang' : 'Barang sudah tersimpan',
        message: added
            ? widget.product.title
            : 'Produk ini sudah ada di keranjangmu.',
        type: added ? GlassAlertType.success : GlassAlertType.info,
      );
    } catch (error) {
      if (!mounted) return;
      GlassAlert.show(
        context,
        title: 'Gagal menambahkan barang',
        message: '$error',
        type: GlassAlertType.error,
      );
    } finally {
      if (mounted) setState(() => _addingToCart = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final imageSource = product.imageUrls.isEmpty
        ? null
        : product.imageUrls.first;
    final isOwner = FirebaseAuth.instance.currentUser?.uid == product.sellerId;
    final conditionAccent = _conditionAccent(product.condition);

    return GlassContainer(
      padding: EdgeInsets.zero,
      borderRadius: 18,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (imageSource == null)
                          const _ProductImageFallback()
                        else
                          AdaptiveProductImage(
                            source: imageSource,
                            errorWidget: const _ProductImageFallback(),
                            placeholder: const _ProductImageFallback(
                              loading: true,
                            ),
                          ),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: _PhotoGlassBadge(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: conditionAccent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _shortCondition(product.condition),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.text,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (product.imageUrls.length > 1)
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: _PhotoGlassBadge(
                              dark: true,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.photo_library_outlined,
                                    size: 11,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${product.imageUrls.length}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 3, 11, 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        product.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 12,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                formatRupiah(product.price),
                                style: const TextStyle(
                                  color: AppColors.primaryStrong,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          _MiniGlassAction(
                            isOwner: isOwner,
                            isLoading: _addingToCart,
                            onPressed: isOwner ? null : _addToCart,
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Container(
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primarySoft,
                                  AppColors.primary,
                                ],
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _sellerInitials(product.sellerName),
                              style: const TextStyle(
                                color: AppColors.primaryStrong,
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              product.sellerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.primaryStrong,
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            _timeAgo(product.createdAt),
                            maxLines: 1,
                            style: TextStyle(
                              color: AppColors.text.withValues(alpha: 0.65),
                              fontSize: 8,
                            ),
                          ),
                        ],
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

class _PhotoGlassBadge extends StatelessWidget {
  const _PhotoGlassBadge({required this.child, this.dark = false});

  final Widget child;
  final bool dark;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(999),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: dark
              ? AppColors.text.withValues(alpha: 0.68)
              : Colors.white.withValues(alpha: 0.80),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.82)),
        ),
        child: child,
      ),
    ),
  );
}

class _MiniGlassAction extends StatelessWidget {
  const _MiniGlassAction({
    required this.isOwner,
    required this.isLoading,
    required this.onPressed,
  });

  final bool isOwner;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => GlassContainer(
    width: 32,
    height: 32,
    padding: EdgeInsets.zero,
    borderRadius: 999,
    alignment: Alignment.center,
    child: isOwner
        ? const Icon(
            Icons.storefront_outlined,
            color: AppColors.primaryStrong,
            size: 16,
          )
        : IconButton(
            tooltip: 'Tambah ke keranjang',
            onPressed: isLoading ? null : onPressed,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            icon: isLoading
                ? const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.7,
                      color: AppColors.primaryStrong,
                    ),
                  )
                : const Icon(
                    Icons.add_shopping_cart_rounded,
                    color: AppColors.primaryStrong,
                    size: 16,
                  ),
          ),
  );
}

Color _conditionAccent(String condition) {
  if (condition.startsWith('Brand New') || condition.startsWith('Like New')) {
    return AppColors.success;
  }
  if (condition.startsWith('Sangat Baik') || condition.startsWith('Baik')) {
    return AppColors.primary;
  }
  if (condition.startsWith('Cukup Baik') ||
      condition.startsWith('Layak Pakai')) {
    return AppColors.warning;
  }
  if (condition == '95% Mulus') return AppColors.primary;
  if (condition == 'Good Condition') return AppColors.success;
  return AppColors.primaryStrong;
}

String _shortCondition(String condition) {
  if (condition.startsWith('Brand New')) return 'Brand New';
  if (condition.startsWith('Like New')) return 'Like New';
  if (condition.startsWith('Sangat Baik')) return 'Sangat Baik';
  if (condition.startsWith('Cukup Baik')) return 'Cukup Baik';
  if (condition.startsWith('Layak Pakai')) return 'Layak Pakai';
  if (condition.startsWith('Baik')) return 'Baik';
  if (condition == 'Good Condition') return 'Good';
  return condition;
}

String _sellerInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'P';
  if (parts.length == 1) return parts.first.characters.first.toUpperCase();
  return '${parts.first.characters.first}${parts.last.characters.first}'
      .toUpperCase();
}

String _timeAgo(DateTime? createdAt) {
  if (createdAt == null) return 'Baru saja';
  final age = DateTime.now().difference(createdAt);
  if (age.isNegative || age.inMinutes < 1) return 'Baru saja';
  if (age.inHours < 1) return '${age.inMinutes}m lalu';
  if (age.inDays < 1) return '${age.inHours}j lalu';
  if (age.inDays < 7) return '${age.inDays}h lalu';
  if (age.inDays < 30) return '${age.inDays ~/ 7}mg lalu';
  return '${age.inDays ~/ 30}bl lalu';
}

class _ProductImageFallback extends StatelessWidget {
  const _ProductImageFallback({this.loading = false});
  final bool loading;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.surface,
    child: Center(
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            )
          : const Icon(
              Icons.checkroom_rounded,
              size: 34,
              color: AppColors.primaryStrong,
            ),
    ),
  );
}
