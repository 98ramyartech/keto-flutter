import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../models/gallery_image.dart';
import 'gallery_cache_service.dart';
import 'gallery_repository.dart';
import 'image_processing_service.dart';

class GalleryService {
  GalleryService._();

  static final GalleryService instance = GalleryService._();

  final GalleryCacheService _cache = GalleryCacheService.instance;
  final GalleryRepository _repo = GalleryRepository();
  final Connectivity _connectivity = Connectivity();

  final StreamController<List<GalleryImage>> _controller =
      StreamController<List<GalleryImage>>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  List<GalleryImage> _images = [];
  Set<String> _deleted = {};
  bool _initialized = false;
  bool _syncing = false;
  bool _loadingPage = false;
  bool _remoteExhausted = false;
  int? _lastCreatedAt;
  static const int _remotePageSize = 60;
  static const Duration _prefetchDelay = Duration(milliseconds: 60);

  Stream<List<GalleryImage>> get stream => _controller.stream;
  List<GalleryImage> get images => List.unmodifiable(_images);

  Future<void> init() async {
    if (_initialized) return;
    await _cache.init();
    _images = await _cache.loadImages();
    _deleted = await _cache.loadDeletedUrls();
    _emit();
    _initialized = true;
    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      if (_isOnlineResults(results)) {
        _handleOnline();
      }
    });
    await _handleOnline();
  }

  Future<void> dispose() async {
    await _connectivitySub?.cancel();
  }

  Future<void> refreshRemote({bool reset = true}) async {
    if (!await _isOnline()) return;
    try {
      if (reset) {
        _remoteExhausted = false;
        _lastCreatedAt = null;
      }
      final remote = await _repo.fetchPage(limit: _remotePageSize);
      if (remote.isEmpty) {
        _remoteExhausted = true;
        return;
      }
      _mergeRemotePage(remote);
      for (final image in remote) {
        await _cache.upsertImage(image);
      }
      _lastCreatedAt = remote.last.createdAt;
      _remoteExhausted = remote.length < _remotePageSize;
      await _cache.setLastSync(DateTime.now().millisecondsSinceEpoch);
      _emit();
    } catch (_) {
      // Keep local cache if remote fails.
    }
  }

  Future<GalleryImage> addImage(
    ProcessedImage processed, {
    String category = '',
  }) async {
    await init();
    final existing = _findByDataUri(processed.dataUri);
    if (existing != null) {
      return existing;
    }
    if (_deleted.contains(processed.dataUri)) {
      await _cache.unmarkDeletedUrl(processed.dataUri);
      _deleted.remove(processed.dataUri);
    }
    final local = GalleryImage.local(
      dataUri: processed.dataUri,
      width: processed.width,
      height: processed.height,
      byteSize: processed.byteSize,
      category: category,
    );
    _images.insert(0, local);
    await _cache.upsertImage(local);
    await _cache.enqueue(local);
    _emit();

    if (await _isOnline()) {
      await syncPending();
    }
    return local;
  }

  Future<void> deleteImage(GalleryImage image) async {
    await init();
    final dataUri = image.dataUri.trim();
    final idsToRemove = <String>{image.id};
    if (dataUri.isNotEmpty) {
      for (final img in _images) {
        if (img.dataUri == dataUri) idsToRemove.add(img.id);
      }
    }
    _images.removeWhere(
      (i) => idsToRemove.contains(i.id),
    );
    for (final id in idsToRemove) {
      await _cache.removeImage(id);
      await _cache.removeFromQueue(id);
    }
    if (dataUri.isNotEmpty) {
      await _cache.markDeletedUrl(dataUri);
      _deleted.add(dataUri);
    }
    _emit();
    if (image.isSynced) {
      try {
        await _repo.delete(image.id);
      } catch (_) {
        // Ignore remote deletion failures.
      }
    }
  }

  Future<void> updateImage(GalleryImage image) async {
    await init();
    _replaceImage(image.id, image);
    await _cache.upsertImage(image);
    if (!image.isSynced) {
      await _cache.enqueue(image);
    }
    _emit();
    if (image.isSynced) {
      try {
        await _repo.update(image.id, image.toMap(includeId: false));
      } catch (_) {
        // ignore update failures; will refresh on next sync
      }
    } else {
      if (await _isOnline()) {
        await syncPending();
      }
    }
  }

  Future<int> importExternalImages(Iterable<String> urls) async {
    await init();
    final existing = _images.map((i) => i.dataUri).toSet();
    var added = 0;
    for (final raw in urls) {
      final url = raw.trim();
      if (url.isEmpty) continue;
      if (_deleted.contains(url)) continue;
      if (existing.contains(url)) continue;
      final local = GalleryImage.local(
        dataUri: url,
        width: 0,
        height: 0,
        byteSize: url.length,
      );
      _images.insert(0, local);
      await _cache.upsertImage(local);
      await _cache.enqueue(local);
      existing.add(url);
      added++;
    }
    if (added > 0) {
      _emit();
      if (await _isOnline()) {
        await syncPending();
      }
    }
    return added;
  }

  Future<void> syncPending() async {
    if (_syncing) return;
    if (!await _isOnline()) return;
    _syncing = true;
    try {
      final queue = await _cache.loadQueue();
      for (final image in queue) {
        try {
          final synced = _images.firstWhere(
            (i) => i.dataUri == image.dataUri && i.isSynced,
            orElse: () => const GalleryImage(
              id: '',
              dataUri: '',
              createdAt: 0,
              width: 0,
              height: 0,
              byteSize: 0,
            ),
          );
          if (synced.id.isNotEmpty) {
            _replaceImage(image.id, synced);
            await _cache.removeFromQueue(image.id);
            await _cache.upsertImage(synced);
            continue;
          }
          final uploaded = await _repo.create(image);
          _replaceImage(image.id, uploaded);
          await _cache.removeFromQueue(image.id);
          await _cache.upsertImage(uploaded);
        } catch (_) {
          // Keep item in queue to retry later.
        }
      }
      _emit();
    } finally {
      _syncing = false;
    }
  }

  void _replaceImage(String oldId, GalleryImage updated) {
    final index = _images.indexWhere((i) => i.id == oldId);
    if (index == -1) {
      _images.insert(0, updated);
      return;
    }
    _images[index] = updated;
  }

  void _mergeRemotePage(List<GalleryImage> remote) {
    final byData = <String, GalleryImage>{};
    for (final image in _images) {
      if (_deleted.contains(image.dataUri)) continue;
      final existing = byData[image.dataUri];
      if (existing == null) {
        byData[image.dataUri] = image;
      } else if (!existing.isSynced && image.isSynced) {
        byData[image.dataUri] = image;
      }
    }
    for (final image in remote) {
      if (_deleted.contains(image.dataUri)) continue;
      final existing = byData[image.dataUri];
      if (existing == null || (!existing.isSynced && image.isSynced)) {
        byData[image.dataUri] = image;
      }
    }
    final unsynced = <GalleryImage>[];
    final synced = <GalleryImage>[];
    for (final image in byData.values) {
      if (image.isSynced) {
        synced.add(image);
      } else {
        unsynced.add(image);
      }
    }
    synced.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _images = [...unsynced, ...synced];
  }

  GalleryImage? _findByDataUri(String dataUri) {
    GalleryImage? existing;
    for (final image in _images) {
      if (image.dataUri != dataUri) continue;
      if (existing == null) {
        existing = image;
      } else if (!existing.isSynced && image.isSynced) {
        existing = image;
      }
    }
    return existing;
  }

  Future<void> _handleOnline() async {
    await refreshRemote();
    await syncPending();
  }

  Future<void> loadMoreRemote() async {
    if (_loadingPage || _remoteExhausted) return;
    if (!await _isOnline()) return;
    _loadingPage = true;
    try {
      final remote = await _repo.fetchPage(
        limit: _remotePageSize,
        startAfterCreatedAt: _lastCreatedAt,
      );
      if (remote.isEmpty) {
        _remoteExhausted = true;
        return;
      }
      _mergeRemotePage(remote);
      for (final image in remote) {
        await _cache.upsertImage(image);
      }
      _lastCreatedAt = remote.last.createdAt;
      _remoteExhausted = remote.length < _remotePageSize;
      _emit();
    } catch (_) {
      // Ignore paging failures; can retry later.
    } finally {
      _loadingPage = false;
    }
  }

  Future<void> prefetchAll({int maxItems = 400}) async {
    final unlimited = maxItems <= 0;
    if (!await _isOnline()) return;
    while (!_remoteExhausted) {
      if (!unlimited && _images.length >= maxItems) return;
      await loadMoreRemote();
      await Future<void>.delayed(_prefetchDelay);
      if (!_initialized) break;
      if (!await _isOnline()) break;
    }
  }

  Future<bool> _isOnline() async {
    final results = await _connectivity.checkConnectivity();
    return _isOnlineResults(results);
  }

  bool _isOnlineResults(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  void _emit() {
    if (_controller.isClosed) return;
    _controller.add(List.unmodifiable(_images));
  }
}
