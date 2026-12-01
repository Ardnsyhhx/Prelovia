import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../../auth/presentation/auth_gate.dart';
import '../../auth/presentation/auth_widgets.dart';

class SplashIntroScreen extends StatefulWidget {
  const SplashIntroScreen({super.key});

  @override
  State<SplashIntroScreen> createState() => _SplashIntroScreenState();
}

class _SplashIntroScreenState extends State<SplashIntroScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _contentController;
  late final AnimationController _pulseController;
  late final Animation<Offset> _logoSlide;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _pulse;

  bool _showWelcome = false;
  bool _loadingSession = false;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );
    _logoSlide = Tween<Offset>(begin: const Offset(0, 2.1), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _introController, curve: Curves.easeOutCubic),
        );
    _logoFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0, 0.82, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.88, end: 1).animate(
      CurvedAnimation(parent: _introController, curve: Curves.easeOutCubic),
    );
    _pulse = Tween<double>(begin: 0.38, end: 1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _introController.forward().whenComplete(_finishLogoIntro);
  }

  Future<void> _finishLogoIntro() async {
    if (!mounted) return;
    if (FirebaseAuth.instance.currentUser != null) {
      setState(() => _loadingSession = true);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (mounted) _openAuthGate();
      return;
    }
    setState(() => _showWelcome = true);
    _contentController.forward();
    _pulseController.repeat(reverse: true);
  }

  void _openAuthGate() {
    if (_navigating || !mounted) return;
    setState(() => _navigating = true);
    Navigator.of(context).pushReplacement<void, void>(_authGateRoute());
  }

  PageRouteBuilder<void> _authGateRoute() => PageRouteBuilder<void>(
    pageBuilder: (context, animation, secondaryAnimation) => const AuthGate(),
    transitionDuration: const Duration(milliseconds: 500),
    reverseTransitionDuration: const Duration(milliseconds: 350),
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(opacity: animation, child: child),
  );

  Widget _staggered(Widget child, double begin) {
    final animation = CurvedAnimation(
      parent: _contentController,
      curve: Interval(begin, 1, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.16),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  @override
  void dispose() {
    _introController.dispose();
    _contentController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _showWelcome && !_loadingSession ? _openAuthGate : null,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SkyMeshBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FadeTransition(
                          opacity: _logoFade,
                          child: SlideTransition(
                            position: _logoSlide,
                            child: ScaleTransition(
                              scale: _logoScale,
                              child: const Hero(
                                tag: 'prelovia_logo',
                                child: AuthLogo(),
                              ),
                            ),
                          ),
                        ),
                        AnimatedSize(
                          alignment: Alignment.topCenter,
                          duration: const Duration(milliseconds: 480),
                          curve: Curves.easeOutCubic,
                          child: !_showWelcome
                              ? const SizedBox.shrink()
                              : Column(
                                  children: [
                                    const SizedBox(height: 20),
                                    _staggered(_welcomeHeading(), 0.02),
                                    const SizedBox(height: 18),
                                    _staggered(
                                      _highlight(
                                        Icons.verified_outlined,
                                        'Barang Preloved Terkurasi',
                                      ),
                                      0.12,
                                    ),
                                    const SizedBox(height: 9),
                                    _staggered(
                                      _highlight(
                                        Icons.chat_bubble_outline_rounded,
                                        'Nego & Chat Langsung Penjual',
                                      ),
                                      0.24,
                                    ),
                                    const SizedBox(height: 9),
                                    _staggered(
                                      _highlight(
                                        Icons.account_balance_wallet_outlined,
                                        'Transaksi & Saldo Transparan',
                                      ),
                                      0.36,
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                child: SizedBox(
                  height: 36,
                  child: Center(
                    child: _loadingSession
                        ? const Text(
                            'Memuat Prelovia...',
                            style: TextStyle(
                              color: AppColors.primaryStrong,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        : _showWelcome
                        ? FadeTransition(
                            opacity: _pulse,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'TAP UNTUK LANJUT',
                                  style: TextStyle(
                                    color: AppColors.primaryStrong,
                                    fontSize: 12,
                                    letterSpacing: 2,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
                                  color: AppColors.primaryStrong,
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _welcomeHeading() => Column(
    children: [
      const Text(
        'Prelovia',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppColors.text,
          fontFamily: 'Georgia',
          fontWeight: FontWeight.w700,
          fontSize: 30,
        ),
      ),
      const SizedBox(height: 7),
      Text(
        'Curated Preloved Marketplace — Temukan & Jual Barang Berkualitas',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppColors.primaryStrong.withValues(alpha: 0.9),
          fontSize: 12,
          height: 1.4,
        ),
      ),
    ],
  );

  Widget _highlight(IconData icon, String label) => GlassContainer(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
    borderRadius: 16,
    child: Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.primarySoft.withValues(alpha: 0.72),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primaryStrong, size: 17),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const Icon(
          Icons.check_circle_rounded,
          color: AppColors.success,
          size: 17,
        ),
      ],
    ),
  );
}