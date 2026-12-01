import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/adaptive_product_image.dart';
import '../../../core/widgets/glass_alert.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/glass_pill_button.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../../product/data/firebase_product_repository.dart';
import '../../product/domain/product_model.dart';
import '../data/firebase_cart_repository.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({
    super.key,
    this.reserveBottomNavigation = false,
    this.onBrowseCatalog,
  });

  final bool reserveBottomNavigation;
  final VoidCallback? onBrowseCatalog;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final Set<String> _selectedProductIds = {};
  final Set<String> _availableProductIds = {};
  final Set<String> _knownCartIds = {};
  List<ProductModel> _cartItems = const [];
  StreamSubscription<List<ProductModel>>? _cartSubscription;
  Object? _streamError;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _isLoading = false;
      return;
    }
    _cartSubscription = FirebaseCartRepository.instance
        .watchUserCart(uid)
        .listen(
          _onCartItems,
          onError: (Object error) {
            if (!mounted) return;
            setState(() {
              _streamError = error;
              _isLoading = false;
            });
          },
        );
  }

  void _onCartItems(List<ProductModel> items) {
    if (!mounted) return;
    final nextIds = items.map((item) => item.id).toSet();
    final removedIds = _knownCartIds.difference(nextIds);
    final addedItems = items
        .where((item) => !_knownCartIds.contains(item.id))
        .toList(growable: false);
    setState(() {
      _cartItems = items;
      _knownCartIds
        ..removeAll(removedIds)
        ..addAll(nextIds);
      _selectedProductIds.removeAll(removedIds);
      _availableProductIds.removeAll(removedIds);
      for (final item in addedItems) {
        if (item.status == 'available') _selectedProductIds.add(item.id);
      }
      _streamError = null;
      _isLoading = false;
    });
  }

  void _onAvailabilityChanged(String productId, bool isAvailable) {
    if (!mounted || !_knownCartIds.contains(productId)) return;
    final wasAvailable = _availableProductIds.contains(productId);
    if (wasAvailable == isAvailable &&
        (isAvailable || !_selectedProductIds.contains(productId))) {
      return;
    }
    setState(() {
      if (isAvailable) {
        _availableProductIds.add(productId);
      } else {
        _availableProductIds.remove(productId);
        _selectedProductIds.remove(productId);
      }
    });
  }

  @override
  void dispose() {
    _cartSubscription?.cancel();
    super.dispose();
  }

  Map<String, List<ProductModel>> get _groupedItems {
    final groups = <String, List<ProductModel>>{};
    for (final item in _cartItems) {
      groups.putIfAbsent(item.sellerId, () => []).add(item);
    }
    return groups;
  }

  List<ProductModel> get _selectedAvailableItems => _cartItems
      .where(
        (item) =>
            _selectedProductIds.contains(item.id) &&
            _availableProductIds.contains(item.id),
      )
      .toList(growable: false);

  bool get _allAvailableSelected =>
      _availableProductIds.isNotEmpty &&
      _availableProductIds.every(_selectedProductIds.contains);

  void _toggleAllAvailable() {
    final shouldSelect = !_allAvailableSelected;
    setState(() {
      if (shouldSelect) {
        _selectedProductIds.addAll(_availableProductIds);
      } else {
        _selectedProductIds.removeAll(_availableProductIds);
      }
    });
  }

  void _toggleSeller(String sellerId, bool select) {
    final ids =
        _groupedItems[sellerId]
            ?.map((item) => item.id)
            .where(_availableProductIds.contains) ??
        const <String>[];
    setState(() {
      if (select) {
        _selectedProductIds.addAll(ids);
      } else {
        _selectedProductIds.removeAll(ids);
      }
    });
  }

  Future<void> _removeItem(ProductModel product) async {
    setState(() {
      _selectedProductIds.remove(product.id);
      _availableProductIds.remove(product.id);
    });
    try {
      await FirebaseCartRepository.instance.removeFromCart(product.id);
      if (!mounted) return;
      GlassAlert.show(
        context,
        title: 'Dihapus dari keranjang',
        message: product.title,
        type: GlassAlertType.info,
      );
    } catch (error) {
      if (!mounted) return;
      GlassAlert.show(
        context,
        title: 'Gagal menghapus barang',
        message: '$error',
        type: GlassAlertType.error,
      );
    }
  }

  void _openCheckout() {
    final items = _selectedAvailableItems;
    if (items.isEmpty) {
      GlassAlert.show(
        context,
        title: 'Belum ada produk dipilih',
        message: 'Pilih minimal 1 produk untuk melanjutkan checkout',
        type: GlassAlertType.warning,
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CheckoutScreen(items: items, isFromCart: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedItems = _selectedAvailableItems;
    final selectedTotal = selectedItems.fold<int>(
      0,
      (total, item) => total + item.price,
    );
    final grouped = _groupedItems;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang'),
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.text,
      ),
      extendBodyBehindAppBar: true,
      body: SkyMeshBackground(
        child: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primaryStrong,
                  ),
                )
              : _streamError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Keranjang gagal dimuat: $_streamError',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.text),
                    ),
                  ),
                )
              : _cartItems.isEmpty
              ? _EmptyCart(onBrowse: _browse(context))
              : Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 82, 16, 14),
                        itemCount: grouped.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final entry = grouped.entries.elementAt(index);
                          final available = entry.value
                              .where(
                                (item) =>
                                    _availableProductIds.contains(item.id),
                              )
                              .toList(growable: false);
                          final allSelected =
                              available.isNotEmpty &&
                              available.every(
                                (item) => _selectedProductIds.contains(item.id),
                              );
                          final someSelected = available.any(
                            (item) => _selectedProductIds.contains(item.id),
                          );
                          return _SellerCartGroup(
                            products: entry.value,
                            allSelected: allSelected,
                            partiallySelected: someSelected && !allSelected,
                            onToggleSeller: available.isEmpty
                                ? null
                                : () => _toggleSeller(entry.key, !allSelected),
                            selectedIds: _selectedProductIds,
                            availableIds: _availableProductIds,
                            onToggleItem: (id, selected) => setState(() {
                              if (selected) {
                                _selectedProductIds.add(id);
                              } else {
                                _selectedProductIds.remove(id);
                              }
                            }),
                            onAvailabilityChanged: _onAvailabilityChanged,
                            onRemove: _removeItem,
                          );
                        },
                      ),
                    ),
                    _CartSummary(
                      selectedCount: selectedItems.length,
                      selectedTotal: selectedTotal,
                      allSelected: _allAvailableSelected,
                      partiallySelected:
                          selectedItems.isNotEmpty && !_allAvailableSelected,
                      onToggleAll: _availableProductIds.isEmpty
                          ? null
                          : _toggleAllAvailable,
                      onCheckout: _openCheckout,
                      bottomInset: widget.reserveBottomNavigation ? 108 : 12,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  VoidCallback _browse(BuildContext context) =>
      widget.onBrowseCatalog ??
      () {
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
      };
}

class _SellerCartGroup extends StatelessWidget {
  const _SellerCartGroup({
    required this.products,
    required this.allSelected,
    required this.partiallySelected,
    required this.onToggleSeller,
    required this.selectedIds,
    required this.availableIds,
    required this.onToggleItem,
    required this.onAvailabilityChanged,
    required this.onRemove,
  });

  final List<ProductModel> products;
  final bool allSelected;
  final bool partiallySelected;
  final VoidCallback? onToggleSeller;
  final Set<String> selectedIds;
  final Set<String> availableIds;
  final void Function(String id, bool selected) onToggleItem;
  final void Function(String id, bool available) onAvailabilityChanged;
  final Future<void> Function(ProductModel product) onRemove;

  @override
  Widget build(BuildContext context) {
    final sellerName = products.first.sellerName.trim().isEmpty
        ? 'Penjual Prelovia'
        : products.first.sellerName;
    return GlassContainer(
      padding: const EdgeInsets.all(12),
      borderRadius: 20,
      child: Column(
        children: [
          Row(
            children: [
              Checkbox(
                tristate: true,
                value: allSelected
                    ? true
                    : partiallySelected
                    ? null
                    : false,
                onChanged: onToggleSeller == null
                    ? null
                    : (_) => onToggleSeller!(),
                activeColor: AppColors.primaryStrong,
              ),
              _SellerAvatar(name: sellerName),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  sellerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              const Icon(
                Icons.storefront_outlined,
                color: AppColors.primaryStrong,
                size: 18,
              ),
            ],
          ),
          const Divider(height: 14, color: AppColors.primarySoft),
          for (var index = 0; index < products.length; index++) ...[
            if (index > 0) const SizedBox(height: 9),
            _CartProductTile(
              product: products[index],
              selected: selectedIds.contains(products[index].id),
              onToggle: (selected) =>
                  onToggleItem(products[index].id, selected),
              onAvailabilityChanged: onAvailabilityChanged,
              onRemove: onRemove,
            ),
          ],
        ],
      ),
    );
  }
}

class _CartProductTile extends StatefulWidget {
  const _CartProductTile({
    required this.product,
    required this.selected,
    required this.onToggle,
    required this.onAvailabilityChanged,
    required this.onRemove,
  });

  final ProductModel product;
  final bool selected;
  final ValueChanged<bool> onToggle;
  final void Function(String id, bool available) onAvailabilityChanged;
  final Future<void> Function(ProductModel product) onRemove;

  @override
  State<_CartProductTile> createState() => _CartProductTileState();
}

class _CartProductTileState extends State<_CartProductTile> {
  late Stream<bool> _availabilityStream;
  bool? _lastReportedAvailability;

  @override
  void initState() {
    super.initState();
    _availabilityStream = FirebaseProductRepository.instance
        .watchProductAvailability(widget.product.id);
  }

  @override
  void didUpdateWidget(covariant _CartProductTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id) {
      _availabilityStream = FirebaseProductRepository.instance
          .watchProductAvailability(widget.product.id);
      _lastReportedAvailability = null;
    }
  }

  void _reportAvailability(bool available) {
    if (_lastReportedAvailability == available) return;
    _lastReportedAvailability = available;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onAvailabilityChanged(widget.product.id, available);
      }
    });
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
    stream: _availabilityStream,
    builder: (context, snapshot) {
      final isChecking = !snapshot.hasData && !snapshot.hasError;
      final isAvailable = snapshot.hasData && snapshot.data == true;
      final isSoldOut =
          snapshot.hasError || (snapshot.hasData && snapshot.data != true);
      if (snapshot.hasData || snapshot.hasError) {
        _reportAvailability(isAvailable);
      }
      final product = widget.product;
      final emphasizeCondition =
          product.condition.startsWith('Brand New') ||
          product.condition.startsWith('Like New');
      return Container(
        padding: const EdgeInsets.fromLTRB(7, 8, 5, 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.56),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.75)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Checkbox(
                    value: isAvailable && widget.selected,
                    onChanged: isAvailable
                        ? (selected) => widget.onToggle(selected ?? false)
                        : null,
                    activeColor: AppColors.primaryStrong,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                Expanded(
                  child: Opacity(
                    opacity: isSoldOut ? 0.65 : 1,
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 62,
                            height: 66,
                            child: product.imageUrls.isEmpty
                                ? const _CartImageFallback()
                                : AdaptiveProductImage(
                                    source: product.imageUrls.first,
                                    errorWidget: const _CartImageFallback(),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                product.condition,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: emphasizeCondition
                                      ? AppColors.success
                                      : AppColors.primaryStrong,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 5),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _formatRupiah(product.price),
                                  style: const TextStyle(
                                    color: AppColors.primaryStrong,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus barang',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => widget.onRemove(product),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.danger,
                    size: 21,
                  ),
                ),
              ],
            ),
            if (isSoldOut)
              Padding(
                padding: const EdgeInsets.only(left: 42, top: 5),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.22),
                      ),
                    ),
                    child: const Text(
                      'Terjual / Out of Stock',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              )
            else if (isChecking)
              const Padding(
                padding: EdgeInsets.only(left: 42, top: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Memeriksa stok...',
                    style: TextStyle(
                      color: AppColors.primaryStrong,
                      fontSize: 9,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _CartSummary extends StatelessWidget {
  const _CartSummary({
    required this.selectedCount,
    required this.selectedTotal,
    required this.allSelected,
    required this.partiallySelected,
    required this.onToggleAll,
    required this.onCheckout,
    required this.bottomInset,
  });

  final int selectedCount;
  final int selectedTotal;
  final bool allSelected;
  final bool partiallySelected;
  final VoidCallback? onToggleAll;
  final VoidCallback onCheckout;
  final double bottomInset;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(14, 8, 14, bottomInset),
    child: GlassContainer(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 12),
      borderRadius: 20,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Checkbox(
                tristate: true,
                value: allSelected
                    ? true
                    : partiallySelected
                    ? null
                    : false,
                onChanged: onToggleAll == null ? null : (_) => onToggleAll!(),
                activeColor: AppColors.primaryStrong,
                visualDensity: VisualDensity.compact,
              ),
              const Expanded(
                child: Text(
                  'Pilih Semua',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$selectedCount produk dipilih',
                style: const TextStyle(
                  color: AppColors.primaryStrong,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const Divider(height: 13, color: AppColors.primarySoft),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total barang dipilih',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                _formatRupiah(selectedTotal),
                style: const TextStyle(
                  color: AppColors.primaryStrong,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GlassPillButton(label: 'Checkout', onPressed: onCheckout),
        ],
      ),
    ),
  );
}

class _SellerAvatar extends StatelessWidget {
  const _SellerAvatar({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        colors: [AppColors.primarySoft, AppColors.primary],
      ),
    ),
    child: Text(
      _sellerInitials(name),
      style: const TextStyle(
        color: AppColors.primaryStrong,
        fontWeight: FontWeight.w700,
        fontSize: 10,
      ),
    ),
  );
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart({required this.onBrowse});
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.72),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              size: 38,
              color: AppColors.primaryStrong,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Keranjang masih kosong',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Temukan barang preloved favoritmu dan simpan di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.primaryStrong, height: 1.45),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: onBrowse,
            icon: const Icon(Icons.explore_outlined),
            label: const Text('Jelajahi Katalog'),
          ),
        ],
      ),
    ),
  );
}

class _CartImageFallback extends StatelessWidget {
  const _CartImageFallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.surface,
    child: Center(
      child: Icon(Icons.checkroom_rounded, color: AppColors.primaryStrong),
    ),
  );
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

String _formatRupiah(int amount) =>
    'Rp ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
