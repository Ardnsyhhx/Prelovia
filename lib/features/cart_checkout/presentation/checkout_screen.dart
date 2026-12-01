import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/adaptive_product_image.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/glass_alert.dart';
import '../../../core/widgets/glass_pill_button.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../../auth/data/firebase_auth_repository.dart';
import '../../product/domain/product_model.dart';
import '../../profile_orders/presentation/buyer_orders_screen.dart';
import '../data/firebase_order_repository.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    super.key,
    required this.items,
    this.isFromCart = false,
  });

  final List<ProductModel> items;
  final bool isFromCart;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const _shippingOptions = <_ShippingOption>[
    _ShippingOption(name: 'Reguler (2-3 Hari)', price: 15000),
    _ShippingOption(name: 'Next Day', price: 28000),
    _ShippingOption(name: 'Hemat', price: 10000),
  ];
  static const _paymentMethods = <String>[
    'Virtual Account Bank (Simulasi)',
    'QRIS / E-Wallet (Simulasi)',
    'Bayar di Tempat / COD',
  ];

  final _addressController = TextEditingController(
    text: 'Jl. Kemang Raya No. 24, Jakarta Selatan',
  );
  int _shippingIndex = 0;
  String _paymentMethod = _paymentMethods.first;
  bool _isLoading = false;

  int get _subtotal =>
      widget.items.fold<int>(0, (sum, item) => sum + item.price);
  int get _shippingCost => _shippingOptions[_shippingIndex].price;
  int get _total => _subtotal + _shippingCost;

  Map<String, List<ProductModel>> get _itemsBySeller {
    final grouped = <String, List<ProductModel>>{};
    for (final item in widget.items) {
      grouped.putIfAbsent(item.sellerId, () => []).add(item);
    }
    return grouped;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadSavedAddress());
  }

  Future<void> _loadSavedAddress() async {
    final user = FirebaseAuthRepository.instance.currentUser;
    if (user == null) return;
    try {
      final profile = await FirebaseAuthRepository.instance.getUserProfile(
        user.uid,
      );
      final address = profile['address'] as String? ?? '';
      if (mounted && address.trim().isNotEmpty) {
        setState(() => _addressController.text = address);
      }
    } catch (_) {
      // Keep the editable default address if the profile is not available yet.
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.text,
      ),
      extendBodyBehindAppBar: true,
      body: SkyMeshBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 82, 18, 24),
            children: [
              _sectionTitle('Alamat Pengiriman', Icons.location_on_outlined),
              const SizedBox(height: 10),
              _addressCard(),
              const SizedBox(height: 22),
              _sectionTitle(
                'Barang Dibeli (${widget.items.length})',
                Icons.shopping_bag_outlined,
              ),
              const SizedBox(height: 10),
              if (widget.items.isEmpty)
                const _InfoPanel(text: 'Belum ada barang untuk checkout.')
              else
                ..._itemsBySeller.values.map(_checkoutSellerGroup),
              const SizedBox(height: 22),
              _sectionTitle('Opsi Pengiriman', Icons.local_shipping_outlined),
              const SizedBox(height: 10),
              _shippingCard(),
              const SizedBox(height: 22),
              _sectionTitle(
                'Metode Pembayaran',
                Icons.account_balance_wallet_outlined,
              ),
              const SizedBox(height: 10),
              _paymentCard(),
              const SizedBox(height: 20),
              _priceSummary(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          child: GlassContainer(
            padding: const EdgeInsets.all(12),
            borderRadius: 20,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Tagihan',
                        style: TextStyle(
                          color: AppColors.primaryStrong,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _formatRupiah(_total),
                          style: const TextStyle(
                            color: AppColors.primaryStrong,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: GlassPillButton(
                    label: 'Bayar Sekarang',
                    onPressed: widget.items.isEmpty || _isLoading
                        ? null
                        : _placeOrder,
                    isLoading: _isLoading,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) => Row(
    children: [
      Icon(icon, color: AppColors.primaryStrong, size: 19),
      const SizedBox(width: 8),
      Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ],
  );

  Widget _addressCard() => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white),
      boxShadow: [
        BoxShadow(
          color: AppColors.primaryStrong.withValues(alpha: 0.06),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.place_rounded, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Alamat utama',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
              const SizedBox(height: 5),
              Text(
                _addressController.text,
                style: const TextStyle(
                  color: AppColors.text,
                  height: 1.4,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        TextButton(onPressed: _editAddress, child: const Text('Ubah')),
      ],
    ),
  );

  Widget _checkoutSellerGroup(List<ProductModel> products) {
    final sellerName = products.first.sellerName.isEmpty
        ? 'Penjual Prelovia'
        : products.first.sellerName;
    final sellerSubtotal = products.fold<int>(
      0,
      (total, product) => total + product.price,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassContainer(
        padding: const EdgeInsets.all(11),
        borderRadius: 16,
        child: Column(
          children: [
            Row(
              children: [
                const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.primaryStrong,
                  size: 18,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    sellerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${products.length} barang',
                  style: const TextStyle(
                    color: AppColors.primaryStrong,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
            const Divider(height: 14, color: AppColors.primarySoft),
            for (final product in products) _checkoutItem(product),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Subtotal penjual: ${_formatRupiah(sellerSubtotal)}',
                style: const TextStyle(
                  color: AppColors.primaryStrong,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _checkoutItem(ProductModel product) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 58,
            height: 58,
            child: product.imageUrls.isEmpty
                ? const _CheckoutImageFallback()
                : AdaptiveProductImage(
                    source: product.imageUrls.first,
                    errorWidget: const _CheckoutImageFallback(),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            product.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _formatRupiah(product.price),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
        ),
      ],
    ),
  );

  Widget _shippingCard() => _OptionCard(
    children: [
      RadioGroup<int>(
        groupValue: _shippingIndex,
        onChanged: (value) => setState(() => _shippingIndex = value ?? 0),
        child: Column(
          children: [
            for (var index = 0; index < _shippingOptions.length; index++)
              RadioListTile<int>(
                value: index,
                activeColor: AppColors.primaryStrong,
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                title: Text(
                  _shippingOptions[index].name,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                secondary: Text(
                  _formatRupiah(_shippingOptions[index].price),
                  style: const TextStyle(
                    color: AppColors.primaryStrong,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _paymentCard() => _OptionCard(
    children: [
      RadioGroup<String>(
        groupValue: _paymentMethod,
        onChanged: (value) =>
            setState(() => _paymentMethod = value ?? _paymentMethods.first),
        child: Column(
          children: [
            for (final method in _paymentMethods)
              RadioListTile<String>(
                value: method,
                activeColor: AppColors.primaryStrong,
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                title: Text(
                  method,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _priceSummary() => GlassContainer(
    padding: const EdgeInsets.all(15),
    borderRadius: 16,
    child: Column(
      children: [
        _PriceRow(label: 'Subtotal barang', amount: _subtotal),
        const SizedBox(height: 8),
        _PriceRow(label: 'Ongkos kirim', amount: _shippingCost),
        const Divider(height: 20),
        _PriceRow(label: 'Total pembayaran', amount: _total, isTotal: true),
      ],
    ),
  );

  Future<void> _editAddress() async {
    final controller = TextEditingController(text: _addressController.text);
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.whiteBlue,
        title: const Text('Ubah alamat pengiriman'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Masukkan alamat lengkap',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated == null || updated.isEmpty || !mounted) return;
    setState(() => _addressController.text = updated);
  }

  Future<void> _placeOrder() async {
    if (widget.items.isEmpty || _addressController.text.trim().isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuthRepository.instance.currentUser;
      if (user == null) {
        throw StateError('Silakan masuk sebelum membuat pesanan.');
      }
      final orders = await FirebaseOrderRepository.instance.createOrder(
        buyerId: user.uid,
        items: widget.items,
        buyerAddress: _addressController.text.trim(),
        shippingOption: _shippingOptions[_shippingIndex].name,
        shippingCost: _shippingCost,
        paymentMethod: _paymentMethod,
        totalAmount: _total,
        isFromCart: widget.isFromCart,
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.whiteBlue,
          icon: const Icon(
            Icons.check_circle_rounded,
            color: AppColors.success,
            size: 42,
          ),
          title: const Text('Pesanan Berhasil Dibuat!'),
          content: Text(
            orders.length == 1
                ? 'Pesananmu sudah tercatat. Kamu bisa melihat statusnya di halaman pesanan.'
                : '${orders.length} pesanan penjual berhasil dibuat dan siap dilacak.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Lihat Pesanan'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const BuyerOrdersScreen()),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      GlassAlert.show(
        context,
        title: 'Checkout gagal',
        message: _orderErrorMessage(error),
        type: GlassAlertType.error,
      );
    }
  }

  String _orderErrorMessage(Object error) => error is FirebaseException
      ? 'Checkout gagal: ${error.message ?? error.code}'
      : error is StateError || error is ArgumentError
      ? error.toString().replaceFirst(
          RegExp(r'^(Bad state|Invalid argument): '),
          '',
        )
      : 'Checkout gagal. Periksa koneksi lalu coba kembali.';
}

class _ShippingOption {
  const _ShippingOption({required this.name, required this.price});
  final String name;
  final int price;
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.84),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white),
    ),
    child: Column(children: children),
  );
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.amount,
    this.isTotal = false,
  });
  final String label;
  final int amount;
  final bool isTotal;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            color: isTotal ? AppColors.primaryStrong : AppColors.text,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
      Text(
        _formatRupiah(amount),
        style: TextStyle(
          color: AppColors.primaryStrong,
          fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
    ],
  );
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(14),
    child: Text(text, style: const TextStyle(color: AppColors.primaryStrong)),
  );
}

class _CheckoutImageFallback extends StatelessWidget {
  const _CheckoutImageFallback();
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
