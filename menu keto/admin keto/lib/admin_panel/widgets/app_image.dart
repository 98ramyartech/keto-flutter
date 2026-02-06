import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

bool isDataImage(String source) {
  return source.trim().startsWith('data:image/');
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
  return CachedNetworkImageProvider(trimmed);
}

class AppImage extends StatelessWidget {
  final String source;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final double? width;
  final double? height;
  final int? cacheWidth;
  final int? cacheHeight;

  const AppImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.width,
    this.height,
    this.cacheWidth,
    this.cacheHeight,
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
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        gaplessPlayback: true,
      );
    }
    return CachedNetworkImage(
      imageUrl: trimmed,
      fit: fit,
      width: width,
      height: height,
      memCacheWidth: cacheWidth,
      memCacheHeight: cacheHeight,
      placeholder: (context, url) => holder,
      errorWidget: (context, url, error) => fallback,
    );
  }
}
