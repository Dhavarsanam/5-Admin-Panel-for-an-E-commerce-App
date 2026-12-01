import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'effects.dart';

/// Asks the Unsplash CDN for a size that fits the widget instead of the full photo.
String sizedImageUrl(String url, double logicalWidth, double dpr) {
  if (!url.contains('images.unsplash.com')) return url;
  final px = (logicalWidth * dpr).clamp(96, 1400).round();
  // Round up to steps so nearby sizes share one cached file.
  final step = ((px + 159) ~/ 160) * 160;
  return url.replaceFirst(RegExp(r'w=\d+'), 'w=$step');
}

/// Network photo that is cached on disk, shows a shimmering placeholder,
/// fades in when ready and falls back to [fallback] if loading fails.
class NetImage extends StatelessWidget {
  const NetImage({
    super.key,
    this.url,
    this.bytes,
    required this.fallback,
    this.width,
    this.fit = BoxFit.cover,
  });

  final String? url;
  final Uint8List? bytes;
  final Widget fallback;

  /// Logical width the image is shown at, used to request a fitting size.
  final double? width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (bytes != null) {
      return Image.memory(bytes!, fit: fit, gaplessPlayback: true, width: double.infinity, height: double.infinity);
    }
    if (url == null) return fallback;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final resolved = width == null ? url! : sizedImageUrl(url!, width!, dpr);
    return CachedNetworkImage(
      imageUrl: resolved,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      memCacheWidth: width == null ? null : (width! * dpr).round(),
      fadeInDuration: const Duration(milliseconds: 450),
      fadeOutDuration: const Duration(milliseconds: 150),
      fadeInCurve: Curves.easeOutCubic,
      placeholder: (_, _) => Stack(
        fit: StackFit.expand,
        children: [
          fallback,
          Shimmer(child: ColoredBox(color: AppColors.overlay.withValues(alpha: 0.08))),
        ],
      ),
      errorWidget: (_, _, _) => fallback,
    );
  }
}
