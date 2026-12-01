import 'dart:async';

import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum GlassAlertType { success, warning, error, info }

abstract final class GlassAlert {
  static OverlayEntry? _activeEntry;

  static void show(
    BuildContext context, {
    required String title,
    required String message,
    GlassAlertType type = GlassAlertType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final previous = _activeEntry;
    _activeEntry = null;
    if (previous?.mounted ?? false) previous!.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _GlassAlertOverlay(
        title: title,
        message: message,
        type: type,
        duration: duration,
        onDismiss: () {
          if (_activeEntry != entry) return;
          _activeEntry = null;
          if (entry.mounted) entry.remove();
        },
      ),
    );
    _activeEntry = entry;
    overlay.insert(entry);
  }
}

class _GlassAlertOverlay extends StatefulWidget {
  const _GlassAlertOverlay({
    required this.title,
    required this.message,
    required this.type,
    required this.duration,
    required this.onDismiss,
  });

  final String title;
  final String message;
  final GlassAlertType type;
  final Duration duration;
  final VoidCallback onDismiss;

  @override
  State<_GlassAlertOverlay> createState() => _GlassAlertOverlayState();
}

class _GlassAlertOverlayState extends State<_GlassAlertOverlay> {
  Timer? _timer;
  bool _visible = false;

  Color get _accent => switch (widget.type) {
    GlassAlertType.success => AppColors.success,
    GlassAlertType.warning => AppColors.warning,
    GlassAlertType.error => AppColors.danger,
    GlassAlertType.info => AppColors.primary,
  };

  IconData get _icon => switch (widget.type) {
    GlassAlertType.success => Icons.check_circle_rounded,
    GlassAlertType.warning => Icons.warning_amber_rounded,
    GlassAlertType.error => Icons.error_rounded,
    GlassAlertType.info => Icons.info_rounded,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visible = true);
    });
    _timer = Timer(widget.duration, _dismiss);
  }

  void _dismiss() {
    if (!mounted) return;
    setState(() => _visible = false);
    Future<void>.delayed(const Duration(milliseconds: 280), widget.onDismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    top: 8,
    left: 16,
    right: 16,
    child: SafeArea(
      bottom: false,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, -1.5),
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: _visible ? 1 : 0,
          duration: const Duration(milliseconds: 250),
          child: Material(
            color: Colors.transparent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(15, 13, 16, 13),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.86),
                        AppColors.surface.withValues(alpha: 0.76),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.92),
                      width: 1.2,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryStrong.withValues(alpha: 0.16),
                        blurRadius: 22,
                        offset: const Offset(0, 9),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _accent.withValues(alpha: 0.13),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(_icon, color: _accent, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.title,
                              style: const TextStyle(
                                color: AppColors.text,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              widget.message,
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
