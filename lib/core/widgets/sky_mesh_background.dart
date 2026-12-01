import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class SkyMeshBackground extends StatelessWidget {
  const SkyMeshBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.surface,
                AppColors.primarySoft,
                AppColors.whiteBlue,
              ],
              stops: [0, 0.52, 1],
            ),
          ),
        ),
        const Positioned(
          top: -90,
          right: -55,
          child: _Lens(size: 250, color: Color(0x66FFFFFF)),
        ),
        const Positioned(
          left: -100,
          top: 250,
          child: _Lens(size: 230, color: Color(0x557DD3FC)),
        ),
        const Positioned(
          right: -58,
          bottom: -105,
          child: _Lens(size: 260, color: Color(0x66FFFFFF)),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _Lens extends StatelessWidget {
  const _Lens({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.62),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(color: color, blurRadius: 48, spreadRadius: 8),
            BoxShadow(
              color: AppColors.primaryStrong.withValues(alpha: 0.07),
              blurRadius: 32,
              spreadRadius: 2,
            ),
          ],
        ),
      ),
    );
  }
}
