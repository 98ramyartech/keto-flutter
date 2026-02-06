import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class ImageCacheService {
  ImageCacheService._();

  static final ImageCacheService instance = ImageCacheService._();
  final CacheManager _cache = CacheManager(
    Config(
      'menuImageCache',
      stalePeriod: const Duration(days: 3650),
      maxNrOfCacheObjects: 5000,
    ),
  );

  CacheManager get cacheManager => _cache;

  Future<void> prefetchAll(Iterable<String> urls) async {
    final unique = <String>{};
    for (final url in urls) {
      final trimmed = url.trim();
      if (trimmed.isNotEmpty) {
        if (trimmed.startsWith('data:image/')) continue;
        unique.add(trimmed);
      }
    }
    for (final url in unique) {
      try {
        await _cache.downloadFile(url);
      } catch (_) {
        // Ignore cache failures; network might be offline.
      }
    }
  }
}
