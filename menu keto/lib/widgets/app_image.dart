import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../services/image_cache_service.dart';

bool isDataImage(String source) {
  return source.trim().startsWith('data:image/');
}

bool isAssetImage(String source) {
  final trimmed = source.trim();
  if (trimmed.isEmpty) return false;
  if (isDataImage(trimmed)) return false;
  if (trimmed.startsWith('http://') ||
      trimmed.startsWith('https://') ||
      trimmed.startsWith('file://')) {
    return false;
  }
  return true;
}

String normalizeAssetPath(String source) {
  final trimmed = source.trim();
  if (trimmed.startsWith('assets/')) return trimmed;
  return 'assets/$trimmed';
}

Uint8List? decodeDataImage(String source) {
  final trimmed = source.trim();
  final comma = trimmed.indexOf(',');
  if (comma == -1) return null;
  try {
    return base64Decode(trimmed.substring(comma + 1));
  } catch (_) {
    return null;
  }
}

ImageProvider? appImageProvider(String source) {
  final trimmed = source.trim();
  if (trimmed.isEmpty) return null;
  if (isDataImage(trimmed)) {
    final bytes = decodeDataImage(trimmed);
    if (bytes == null) return null;
    return MemoryImage(bytes);
  }
  if (isAssetImage(trimmed)) {
    return AssetImage(normalizeAssetPath(trimmed));
  }
  return CachedNetworkImageProvider(
    trimmed,
    cacheManager: ImageCacheService.instance.cacheManager,
  );
}

class AppImage extends StatelessWidget {
  final String source;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final double? width;
  final double? height;
  final FilterQuality filterQuality;

  const AppImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.width,
    this.height,
    this.filterQuality = FilterQuality.low,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = source.trim();
    final fallback = errorWidget ?? const SizedBox.shrink();
    final holder = placeholder ?? fallback;
    if (trimmed.isEmpty) return fallback;
    if (isDataImage(trimmed)) {
      final bytes = decodeDataImage(trimmed);
      if (bytes == null) return fallback;
      return Image.memory(
        bytes,
        fit: fit,
        width: width,
        height: height,
        filterQuality: filterQuality,
        gaplessPlayback: true,
      );
    }
    if (isAssetImage(trimmed)) {
      return Image.asset(
        normalizeAssetPath(trimmed),
        fit: fit,
        width: width,
        height: height,
        filterQuality: filterQuality,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }
    return CachedNetworkImage(
      imageUrl: trimmed,
      fit: fit,
      width: width,
      height: height,
      cacheManager: ImageCacheService.instance.cacheManager,
      filterQuality: filterQuality,
      placeholder: (context, url) => holder,
      errorWidget: (context, url, error) => fallback,
    );
  }
}
