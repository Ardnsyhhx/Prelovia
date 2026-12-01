import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../theme/app_colors.dart';
import '../widgets/glass_container.dart';
import '../../features/cart_checkout/presentation/cart_screen.dart';
import '../../features/cart_checkout/data/firebase_cart_repository.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/product/domain/product_model.dart';
import '../../features/profile_orders/presentation/profile_screen.dart';
import '../../features/seller/presentation/seller_dashboard_screen.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _selectedIndex = 0;

  void _selectTab(int index) => setState(() => _selectedIndex = index);

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final pages = <Widget>[
      HomeScreen(onSellTap: () => _selectTab(1)),
      const SellerDashboardScreen(),
      CartScreen(
        key: ValueKey(uid),
        reserveBottomNavigation: true,
        onBrowseCatalog: () => _selectTab(0),
      ),
      ProfileScreen(onOpenSellerDashboard: () => _selectTab(1)),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(index: _selectedIndex, children: pages),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassContainer(
                  padding: const EdgeInsets.all(7),
                  borderRadius: 999,
                  child: Row(
                    children: [
                      _NavItem(
                        icon: Icons.home_rounded,
                        label: 'Beranda',
                        selected: _selectedIndex == 0,
                        onTap: () => _selectTab(0),
                      ),
                      _NavItem(
                        icon: Icons.sell_outlined,
                        label: 'Jual',
                        selected: _selectedIndex == 1,
                        onTap: () => _selectTab(1),
                      ),
                      _NavItem(
                        icon: Icons.shopping_bag_outlined,
                        label: 'Keranjang',
                        selected: _selectedIndex == 2,
                        badgeStream: uid == null
                            ? null
                            : FirebaseCartRepository.instance.watchUserCart(
                                uid,
                              ),
                        onTap: () => _selectTab(2),
                      ),
                      _NavItem(
                        icon: Icons.person_outline_rounded,
                        label: 'Profil',
                        selected: _selectedIndex == 3,
                        onTap: () => _selectTab(3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeStream,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Stream<List<ProductModel>>? badgeStream;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : AppColors.primaryStrong;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: selected ? AppColors.primaryStrong : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildIcon(foreground),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 10,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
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

  Widget _buildIcon(Color foreground) {
    final stream = badgeStream;
    if (stream == null) return Icon(icon, size: 21, color: foreground);
    return StreamBuilder<List<ProductModel>>(
      stream: stream,
      builder: (context, snapshot) {
        final count = snapshot.data?.length ?? 0;
        return SizedBox(
          width: 28,
          height: 25,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 21, color: foreground),
              if (count > 0)
                Positioned(
                  right: -5,
                  top: -3,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 15),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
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
}
