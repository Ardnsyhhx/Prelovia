import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_alert.dart';
import '../../../core/widgets/adaptive_product_image.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../../auth/data/firebase_auth_repository.dart';
import '../../cart_checkout/data/firebase_order_repository.dart';
import '../../cart_checkout/domain/order_model.dart';
import '../../product/domain/product_model.dart';

class BuyerOrdersScreen extends StatefulWidget {
  const BuyerOrdersScreen({super.key});

  @override
  State<BuyerOrdersScreen> createState() => _BuyerOrdersScreenState();
}

class _BuyerOrdersScreenState extends State<BuyerOrdersScreen> {
  static const _filters = [
    ('Semua', null),
    ('Perlu Dikirim', OrderStatus.perluDikirim),
    ('Dikirim', OrderStatus.dikirim),
    ('Selesai', OrderStatus.selesai),
  ];
  String? _selectedStatus;

  @override
  Widget build(BuildContext context) {
    final buyerId = FirebaseAuthRepository.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan Saya'),
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.text,
      ),
      extendBodyBehindAppBar: true,
      body: SkyMeshBackground(
        child: SafeArea(
          child: buyerId == null
              ? const _OrdersEmptyState(hasOrders: false)
              : StreamBuilder<List<OrderModel>>(
                  stream: FirebaseOrderRepository.instance.watchBuyerOrders(
                    buyerId,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryStrong,
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return const _OrdersEmptyState(hasOrders: false);
                    }
                    final orders = snapshot.data ?? const <OrderModel>[];
                    final visible = orders
                        .where(
                          (order) =>
                              _selectedStatus == null ||
                              order.status == _selectedStatus,
                        )
                        .toList();
                    return Column(
                      children: [
                        SizedBox(
                          height: 62,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                            scrollDirection: Axis.horizontal,
                            itemCount: _filters.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final filter = _filters[index];
                              final selected = filter.$2 == _selectedStatus;
                              return ChoiceChip(
                                label: Text(filter.$1),
                                selected: selected,
                                onSelected: (_) =>
                                    setState(() => _selectedStatus = filter.$2),
                                selectedColor: AppColors.primaryStrong,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.78,
                                ),
                                labelStyle: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : AppColors.primaryStrong,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                                side: BorderSide(
                                  color: selected
                                      ? AppColors.primaryStrong
                                      : Colors.white,
                                ),
                                showCheckmark: false,
                              );
                            },
                          ),
                        ),
                        Expanded(
                          child: visible.isEmpty
                              ? _OrdersEmptyState(hasOrders: orders.isNotEmpty)
                              : ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    6,
                                    16,
                                    24,
                                  ),
                                  itemCount: visible.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) =>
                                      _OrderCard(order: visible[index]),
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
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (order.status) {
      OrderStatus.perluDikirim => AppColors.warning,
      OrderStatus.dikirim => AppColors.primary,
      OrderStatus.selesai => AppColors.success,
      _ => AppColors.primaryStrong,
    };
    final firstProduct = order.items.isEmpty ? null : order.items.first;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryStrong.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                size: 17,
                color: AppColors.primaryStrong,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  order.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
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
          if (firstProduct != null)
            _OrderProduct(product: firstProduct, itemCount: order.items.length),
          const SizedBox(height: 12),
          Text(
            'Kurir: ${order.shippingOption}',
            style: const TextStyle(color: AppColors.text, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            'Bayar: ${order.paymentMethod}',
            style: const TextStyle(
              color: AppColors.primaryStrong,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(
                child: Text('Total pesanan', style: TextStyle(fontSize: 11)),
              ),
              Text(
                _formatRupiah(order.totalAmount),
                style: const TextStyle(
                  color: AppColors.primaryStrong,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          if (order.status == OrderStatus.dikirim) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  try {
                    await FirebaseOrderRepository.instance.confirmOrderReceived(
                      order.id,
                      order.sellerId,
                      order.totalAmount,
                    );
                    if (!context.mounted) return;
                    GlassAlert.show(
                      context,
                      title: 'Pesanan diterima',
                      message: 'Saldo penjualan diperbarui.',
                      type: GlassAlertType.success,
                    );
                  } catch (error) {
                    if (!context.mounted) return;
                    GlassAlert.show(
                      context,
                      title: 'Konfirmasi gagal',
                      message: '$error',
                      type: GlassAlertType.error,
                    );
                  }
                },
                icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                label: const Text('Pesanan Diterima'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderProduct extends StatelessWidget {
  const _OrderProduct({required this.product, required this.itemCount});
  final ProductModel product;
  final int itemCount;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 62,
          height: 62,
          child: product.imageUrls.isEmpty
              ? const _OrderImageFallback()
              : AdaptiveProductImage(
                  source: product.imageUrls.first,
                  errorWidget: const _OrderImageFallback(),
                ),
        ),
      ),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
            const SizedBox(height: 5),
            Text(
              itemCount > 1
                  ? '${product.sellerName} · +${itemCount - 1} barang'
                  : product.sellerName,
              style: const TextStyle(
                color: AppColors.primaryStrong,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _OrdersEmptyState extends StatelessWidget {
  const _OrdersEmptyState({required this.hasOrders});
  final bool hasOrders;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 52,
            color: AppColors.primaryStrong,
          ),
          const SizedBox(height: 14),
          Text(
            hasOrders ? 'Belum ada pesanan di status ini' : 'Belum ada pesanan',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pesananmu akan tercatat di sini setelah checkout.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.primaryStrong, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _OrderImageFallback extends StatelessWidget {
  const _OrderImageFallback();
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
