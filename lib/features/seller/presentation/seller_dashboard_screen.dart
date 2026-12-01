import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_alert.dart';
import '../../../core/widgets/adaptive_product_image.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/glass_pill_button.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../../auth/data/firebase_auth_repository.dart';
import '../../cart_checkout/data/firebase_order_repository.dart';
import '../../cart_checkout/domain/order_model.dart';
import '../../product/data/firebase_product_repository.dart';
import '../../product/domain/product_model.dart';
import 'manage_product_screen.dart';

class SellerDashboardScreen extends StatelessWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SkyMeshBackground(
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.storefront_rounded,
                            color: AppColors.primaryStrong,
                            size: 25,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Dashboard Penjual',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Kelola jualan dan pesananmu',
                                  style: TextStyle(
                                    color: AppColors.primaryStrong,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const _SellerBalanceCard(),
                      const SizedBox(height: 13),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const TabBar(
                          dividerColor: Colors.transparent,
                          indicatorSize: TabBarIndicatorSize.tab,
                          indicator: BoxDecoration(
                            color: AppColors.primaryStrong,
                            borderRadius: BorderRadius.all(
                              Radius.circular(999),
                            ),
                          ),
                          labelColor: Colors.white,
                          unselectedLabelColor: AppColors.primaryStrong,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          tabs: [
                            Tab(text: 'Pesanan Masuk'),
                            Tab(text: 'Produk Saya'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Expanded(
                  child: TabBarView(
                    children: [_IncomingOrdersTab(), _MyProductsTab()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SellerBalanceCard extends StatelessWidget {
  const _SellerBalanceCard();

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    return StreamBuilder<Map<String, dynamic>>(
      stream: FirebaseAuthRepository.instance.watchUserProfile(uid),
      builder: (context, profileSnapshot) => StreamBuilder<List<ProductModel>>(
        stream: FirebaseProductRepository.instance.watchSellerProducts(uid),
        builder: (context, productSnapshot) => StreamBuilder<List<OrderModel>>(
          stream: FirebaseOrderRepository.instance.watchSellerOrders(uid),
          builder: (context, orderSnapshot) {
            final balance =
                (profileSnapshot.data?['sellerBalance'] as num?)?.toInt() ?? 0;
            final products = productSnapshot.data ?? const <ProductModel>[];
            final orders = orderSnapshot.data ?? const <OrderModel>[];
            final activeProducts = products
                .where((product) => product.status == 'available')
                .length;
            final toShip = orders
                .where((order) => order.status == OrderStatus.perluDikirim)
                .length;
            return GlassContainer(
              padding: EdgeInsets.zero,
              borderRadius: 20,
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primaryStrong],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Debit Saldo Penjualan',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          color: Colors.white.withValues(alpha: 0.82),
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _formatRupiah(balance),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 13),
                    Row(
                      children: [
                        _Metric(
                          label: 'Barang aktif',
                          value: '$activeProducts',
                        ),
                        const SizedBox(width: 18),
                        _Metric(label: 'Perlu dikirim', value: '$toShip'),
                        const Spacer(),
                        SizedBox(
                          height: 34,
                          child: TextButton(
                            onPressed: () => _showWithdrawDialog(context),
                            style: TextButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primaryStrong,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                              ),
                              textStyle: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: const Text('Tarik Saldo'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showWithdrawDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.whiteBlue,
        icon: const Icon(
          Icons.account_balance_outlined,
          color: AppColors.primaryStrong,
        ),
        title: const Text('Tarik Saldo'),
        content: const Text(
          'Pencairan dana masih berupa simulasi lokal dan belum terhubung ke rekening.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
      Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.76),
          fontSize: 9,
        ),
      ),
    ],
  );
}

class _IncomingOrdersTab extends StatelessWidget {
  const _IncomingOrdersTab();

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    return StreamBuilder<List<OrderModel>>(
      stream: FirebaseOrderRepository.instance.watchSellerOrders(uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Pesanan gagal dimuat: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final orders = snapshot.data!;
        if (orders.isEmpty) {
          return const _DashboardEmptyState(
            icon: Icons.inbox_outlined,
            title: 'Belum ada pesanan masuk',
            detail: 'Pesanan pembeli akan muncul di sini.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 128),
          itemCount: orders.length,
          separatorBuilder: (_, _) => const SizedBox(height: 11),
          itemBuilder: (context, index) =>
              _IncomingOrderCard(order: orders[index]),
        );
      },
    );
  }
}

class _IncomingOrderCard extends StatelessWidget {
  const _IncomingOrderCard({required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (order.status) {
      OrderStatus.perluDikirim => AppColors.warning,
      OrderStatus.dikirim => AppColors.primary,
      OrderStatus.selesai => AppColors.success,
      _ => AppColors.primaryStrong,
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                size: 16,
                color: AppColors.primaryStrong,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  order.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  OrderStatus.label(order.status),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          for (final item in order.items) _OrderProductRow(product: item),
          const SizedBox(height: 9),
          const Text(
            'Alamat pembeli',
            style: TextStyle(
              color: AppColors.primaryStrong,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            order.buyerAddress,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 11,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                size: 15,
                color: AppColors.primaryStrong,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Kurir: ${order.shippingOption}',
                  style: const TextStyle(
                    color: AppColors.primaryStrong,
                    fontSize: 10,
                  ),
                ),
              ),
              Text(
                _formatRupiah(order.totalAmount),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          if (order.status == OrderStatus.perluDikirim) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: GlassPillButton(
                label: 'Serahkan ke Jasa Pengiriman',
                onPressed: () async {
                  try {
                    await FirebaseOrderRepository.instance.markAsShipped(
                      order.id,
                    );
                    if (context.mounted) {
                      GlassAlert.show(
                        context,
                        title: 'Pesanan diperbarui',
                        message: 'Pesanan ditandai sudah diserahkan ke kurir.',
                        type: GlassAlertType.success,
                      );
                    }
                  } catch (error) {
                    if (context.mounted) {
                      GlassAlert.show(
                        context,
                        title: 'Status pesanan gagal diperbarui',
                        message: '$error',
                        type: GlassAlertType.error,
                      );
                    }
                  }
                },
              ),
            ),
          ] else if (order.status == OrderStatus.dikirim) ...[
            const SizedBox(height: 10),
            const Text(
              'Sudah di Jasa Pengiriman · Menunggu Konfirmasi Pembeli',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Text(
              'Selesai · Dana Masuk ke Debit Penjualan (+${_formatRupiah(order.totalAmount)})',
              style: const TextStyle(
                color: AppColors.success,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderProductRow extends StatelessWidget {
  const _OrderProductRow({required this.product});
  final ProductModel product;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 46,
            height: 46,
            child: product.imageUrls.isEmpty
                ? const _SellerImageFallback()
                : AdaptiveProductImage(source: product.imageUrls.first),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            product.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          _formatRupiah(product.price),
          style: const TextStyle(
            color: AppColors.primaryStrong,
            fontWeight: FontWeight.w700,
            fontSize: 10,
          ),
        ),
      ],
    ),
  );
}

class _MyProductsTab extends StatelessWidget {
  const _MyProductsTab();

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    return StreamBuilder<List<ProductModel>>(
      stream: FirebaseProductRepository.instance.watchSellerProducts(uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Produk gagal dimuat: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final products = snapshot.data!;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: GlassPillButton(
                label: '+ Jual Barang Baru',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ManageProductScreen(),
                  ),
                ),
              ),
            ),
            Expanded(
              child: products.isEmpty
                  ? const _DashboardEmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'Belum ada barang',
                      detail: 'Tambahkan barang preloved pertamamu.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 128),
                      itemCount: products.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 9),
                      itemBuilder: (context, index) =>
                          _SellerProductCard(product: products[index]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _SellerProductCard extends StatelessWidget {
  const _SellerProductCard({required this.product});
  final ProductModel product;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 66,
            height: 72,
            child: product.imageUrls.isEmpty
                ? const _SellerImageFallback()
                : AdaptiveProductImage(source: product.imageUrls.first),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.photo_library_outlined,
                    size: 12,
                    color: AppColors.primaryStrong,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${product.imageUrls.length} foto',
                    style: const TextStyle(
                      color: AppColors.primaryStrong,
                      fontSize: 9,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    product.status == 'available' ? 'Tersedia' : 'Terjual',
                    style: TextStyle(
                      color: product.status == 'available'
                          ? AppColors.success
                          : AppColors.warning,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                _formatRupiah(product.price),
                style: const TextStyle(
                  color: AppColors.primaryStrong,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Column(
          children: [
            IconButton(
              tooltip: 'Edit produk',
              visualDensity: VisualDensity.compact,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ManageProductScreen(existingProduct: product),
                ),
              ),
              icon: const Icon(
                Icons.edit_outlined,
                color: AppColors.primaryStrong,
                size: 19,
              ),
            ),
            IconButton(
              tooltip: 'Hapus produk',
              visualDensity: VisualDensity.compact,
              onPressed: () => _confirmDelete(context),
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
                size: 19,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.whiteBlue,
        title: const Text('Hapus barang?'),
        content: Text('“${product.title}” akan dihapus dari katalog Prelovia.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await FirebaseProductRepository.instance.deleteProduct(product.id);
    } catch (error) {
      if (context.mounted) {
        GlassAlert.show(
          context,
          title: 'Produk gagal dihapus',
          message: '$error',
          type: GlassAlertType.error,
        );
      }
      return;
    }
    if (context.mounted) {
      GlassAlert.show(
        context,
        title: 'Barang dihapus',
        message: 'Produk sudah dihapus dari katalog.',
        type: GlassAlertType.success,
      );
    }
  }
}

class _DashboardEmptyState extends StatelessWidget {
  const _DashboardEmptyState({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.primaryStrong, size: 52),
          const SizedBox(height: 13),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.primaryStrong,
              fontSize: 11,
            ),
          ),
        ],
      ),
    ),
  );
}

class _SellerImageFallback extends StatelessWidget {
  const _SellerImageFallback();
  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.surface,
    child: Center(
      child: Icon(Icons.checkroom_rounded, color: AppColors.primaryStrong),
    ),
  );
}

String _formatRupiah(int amount) =>
    'Rp ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
