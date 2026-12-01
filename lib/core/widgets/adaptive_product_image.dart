import 'dart:io';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AdaptiveProductImage extends StatelessWidget {
  const AdaptiveProductImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  });

  final String source;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;

  bool get _isNetworkImage {
    final uri = Uri.tryParse(source);
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
  }

  @override
  Widget build(BuildContext context) {
    if (source.isEmpty) return errorWidget ?? const _DefaultImageFallback();
    final ImageProvider<Object> provider = _isNetworkImage
        ? NetworkImage(source)
        : FileImage(File(source));
    return Image(
      image: provider,
      fit: fit,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
          frame != null || wasSynchronouslyLoaded
          ? child
          : placeholder ?? const _DefaultImageLoading(),
      errorBuilder: (context, error, stackTrace) =>
          errorWidget ?? const _DefaultImageFallback(),
    );
  }
}

class _DefaultImageLoading extends StatelessWidget {
  const _DefaultImageLoading();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.surface,
    child: Center(
      child: SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary,
        ),
      ),
    ),
  );
}

class _DefaultImageFallback extends StatelessWidget {
  const _DefaultImageFallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.surface,
    child: Center(
      child: Icon(
        Icons.image_not_supported_outlined,
        color: AppColors.primaryStrong,
      ),
    ),
  );
}
