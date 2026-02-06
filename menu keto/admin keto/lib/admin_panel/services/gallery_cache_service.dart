import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../models/gallery_image.dart';

class GalleryCacheService {
  GalleryCacheService._();

  static final GalleryCacheService instance = GalleryCacheService._();

  static const String _cacheBox = 'gallery_cache';
  static const String _queueBox = 'gallery_queue';
  static const String _metaBox = 'gallery_meta';
  static const String _deletedKey = 'deleted_urls';

  Box<String>? _cache;
  Box<String>? _queue;
  Box<String>? _meta;

  Future<void> init() async {
    if (Hive.isBoxOpen(_cacheBox) && Hive.isBoxOpen(_queueBox)) return;
    await Hive.initFlutter();
    _cache = await Hive.openBox<String>(_cacheBox);
    _queue = await Hive.openBox<String>(_queueBox);
    _meta = await Hive.openBox<String>(_metaBox);
  }

  Future<List<GalleryImage>> loadImages() async {
    await init();
    final box = _cache!;
    return box.values
        .map((raw) => _decode(raw))
        .whereType<GalleryImage>()
        .toList();
  }

  Future<void> saveImages(List<GalleryImage> images) async {
    await init();
    final box = _cache!;
    await box.clear();
    for (final image in images) {
      await box.put(image.id, _encode(image));
    }
  }

  Future<void> upsertImage(GalleryImage image) async {
    await init();
    await _cache!.put(image.id, _encode(image));
  }

  Future<void> removeImage(String id) async {
    await init();
    await _cache!.delete(id);
  }

  Future<List<GalleryImage>> loadQueue() async {
    await init();
    final box = _queue!;
    return box.values
        .map((raw) => _decode(raw))
        .whereType<GalleryImage>()
        .toList();
  }

  Future<void> enqueue(GalleryImage image) async {
    await init();
    await _queue!.put(image.id, _encode(image));
  }

  Future<void> removeFromQueue(String id) async {
    await init();
    await _queue!.delete(id);
  }

  Future<void> setLastSync(int millis) async {
    await init();
    await _meta!.put('last_sync', millis.toString());
  }

  Future<int> getLastSync() async {
    await init();
    final raw = _meta!.get('last_sync');
    return int.tryParse(raw ?? '') ?? 0;
  }

  Future<Set<String>> loadDeletedUrls() async {
    await init();
    final raw = _meta!.get(_deletedKey);
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<String>().toSet();
      }
    } catch (_) {}
    return <String>{};
  }

  Future<void> markDeletedUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    final existing = await loadDeletedUrls();
    if (!existing.add(trimmed)) return;
    await _meta!.put(_deletedKey, jsonEncode(existing.toList()));
  }

  Future<void> unmarkDeletedUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    final existing = await loadDeletedUrls();
    if (!existing.remove(trimmed)) return;
    await _meta!.put(_deletedKey, jsonEncode(existing.toList()));
  }

  String _encode(GalleryImage image) => jsonEncode(image.toMap());

  GalleryImage? _decode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return GalleryImage.fromMap(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }
}
