import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/glass_alert.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../../auth/data/firebase_auth_repository.dart';
import '../../cart_checkout/data/firebase_order_repository.dart';
import '../../cart_checkout/domain/order_model.dart';
import '../../seller/presentation/seller_dashboard_screen.dart';
import 'buyer_orders_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.onOpenSellerDashboard});

  final VoidCallback? onOpenSellerDashboard;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuthRepository.instance.currentUser;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SkyMeshBackground(
        child: SafeArea(
          child: user == null
              ? const Center(child: Text('Silakan masuk untuk melihat profil.'))
              : StreamBuilder<Map<String, dynamic>>(
                  stream: FirebaseAuthRepository.instance.watchUserProfile(
                    user.uid,
                  ),
                  builder: (context, profileSnapshot) {
                    final profile =
                        profileSnapshot.data ?? const <String, dynamic>{};
                    final name =
                        profile['name'] as String? ??
                        user.displayName ??
                        'Prelovers';
                    final email =
                        profile['email'] as String? ?? user.email ?? '';
                    final photoUrl =
                        profile['photoUrl'] as String? ?? user.photoURL ?? '';
                    return StreamBuilder<List<OrderModel>>(
                      stream: FirebaseOrderRepository.instance.watchBuyerOrders(
                        user.uid,
                      ),
                      builder: (context, ordersSnapshot) {
                        final orders =
                            ordersSnapshot.data ?? const <OrderModel>[];
                        return CustomScrollView(
                          slivers: [
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                14,
                                18,
                                140,
                              ),
                              sliver: SliverList.list(
                                children: [
                                  _profileHeader(
                                    context,
                                    name,
                                    email,
                                    photoUrl,
                                    profile['address'] as String? ?? '',
                                  ),
                                  const SizedBox(height: 16),
                                  _sellerBanner(context),
                                  const SizedBox(height: 24),
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'Status Pesanan Saya',
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).push(
                                              MaterialPageRoute<void>(
                                                builder: (_) =>
                                                    const BuyerOrdersScreen(),
                                              ),
                                            ),
                                        child: const Text(
                                          'Lihat Riwayat Lengkap',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  _OrderStatusSummary(orders: orders),
                                  const SizedBox(height: 18),
                                  const Text(
                                    'Pesanan Aktif',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _ActiveOrders(orders: orders),
                                  const SizedBox(height: 20),
                                  _profileMenu(
                                    context,
                                    profile['address'] as String? ?? '',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _profileHeader(
    BuildContext context,
    String name,
    String email,
    String photoUrl,
    String address,
  ) => GlassContainer(
    padding: const EdgeInsets.all(18),
    borderRadius: 20,
    child: Row(
      children: [
        Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryStrong],
            ),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: photoUrl.isNotEmpty
              ? ClipOval(
                  child: Image.network(
                    photoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _profileInitial(name),
                  ),
                )
              : _profileInitial(name),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 4),
              Text(
                email,
                style: TextStyle(color: AppColors.primaryStrong, fontSize: 11),
              ),
              SizedBox(height: 8),
              _AccountBadge(),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Edit Profil',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => EditProfileScreen(
                name: name,
                email: email,
                photoUrl: photoUrl,
                address: address,
              ),
            ),
          ),
          icon: const Icon(
            Icons.edit_outlined,
            color: AppColors.primaryStrong,
            size: 19,
          ),
        ),
      ],
    ),
  );

  Widget _sellerBanner(BuildContext context) => GlassContainer(
    padding: EdgeInsets.zero,
    borderRadius: 18,
    child: Container(
      padding: const EdgeInsets.fromLTRB(17, 17, 14, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryStrong],
        ),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Punya Barang Preloved?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Beri barang kesayanganmu cerita baru.',
                  style: TextStyle(color: AppColors.primarySoft, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: 'Buka Dashboard Penjual',
            onPressed:
                onOpenSellerDashboard ??
                () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SellerDashboardScreen(),
                  ),
                ),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryStrong,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.arrow_forward_rounded),
          ),
        ],
      ),
    ),
  );

  Widget _profileMenu(BuildContext context, String address) => Container(
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white),
    ),
    child: Column(
      children: [
        ListTile(
          leading: const Icon(
            Icons.location_on_outlined,
            color: AppColors.primaryStrong,
          ),
          title: const Text(
            'Alamat Pengiriman',
            style: TextStyle(fontSize: 13),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => showDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              backgroundColor: AppColors.whiteBlue,
              title: const Text('Alamat Pengiriman'),
              content: Text(
                address.trim().isEmpty
                    ? 'Belum ada alamat tersimpan.'
                    : address,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, indent: 54),
        ListTile(
          leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
          title: const Text(
            'Keluar Akun',
            style: TextStyle(color: AppColors.danger, fontSize: 13),
          ),
          onTap: () async {
            try {
              await FirebaseAuthRepository.instance.signOut();
            } catch (error) {
              if (!context.mounted) return;
              GlassAlert.show(
                context,
                title: 'Gagal keluar',
                message: '$error',
                type: GlassAlertType.error,
              );
            }
          },
        ),
      ],
    ),
  );
}

class _AccountBadge extends StatelessWidget {
  const _AccountBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.primarySoft,
      borderRadius: BorderRadius.circular(999),
    ),
    child: const Text(
      'Akun Pembeli',
      style: TextStyle(
        color: AppColors.primaryStrong,
        fontSize: 9,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _OrderStatusSummary extends StatelessWidget {
  const _OrderStatusSummary({required this.orders});
  final List<OrderModel> orders;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _StatusCount(
        label: 'Perlu Dikirim',
        count: _count(OrderStatus.perluDikirim),
        color: AppColors.warning,
      ),
      const SizedBox(width: 8),
      _StatusCount(
        label: 'Dikirim',
        count: _count(OrderStatus.dikirim),
        color: AppColors.primary,
      ),
      const SizedBox(width: 8),
      _StatusCount(
        label: 'Selesai',
        count: _count(OrderStatus.selesai),
        color: AppColors.success,
      ),
    ],
  );

  int _count(String status) =>
      orders.where((order) => order.status == status).length;
}

class _StatusCount extends StatelessWidget {
  const _StatusCount({
    required this.label,
    required this.count,
    required this.color,
  });
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(color: AppColors.text, fontSize: 9),
          ),
        ],
      ),
    ),
  );
}

class _ActiveOrders extends StatelessWidget {
  const _ActiveOrders({required this.orders});
  final List<OrderModel> orders;

  @override
  Widget build(BuildContext context) {
    final active = orders
        .where((order) => order.status != OrderStatus.selesai)
        .take(3)
        .toList();
    if (active.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.68),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Text(
          'Belum ada pesanan aktif.',
          style: TextStyle(color: AppColors.primaryStrong, fontSize: 12),
        ),
      );
    }
    return Column(
      children: [
        for (final order in active)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.84),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primaryStrong,
                  size: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.items.isEmpty
                            ? order.id
                            : order.items.first.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        OrderStatus.label(order.status),
                        style: const TextStyle(
                          color: AppColors.primaryStrong,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  _formatRupiah(order.totalAmount),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BuyerOrdersScreen(),
              ),
            ),
            child: const Text('Lihat semua pesanan'),
          ),
        ),
      ],
    );
  }
}

Widget _profileInitial(String name) {
  final letter = name.trim().isEmpty
      ? 'P'
      : name.trim().substring(0, 1).toUpperCase();
  return Center(
    child: Text(
      letter,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 28,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

String _formatRupiah(int amount) =>
    'Rp ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
