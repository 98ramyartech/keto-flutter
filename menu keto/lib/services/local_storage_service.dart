import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'cache_file_store.dart';

class LocalStorageService {
  LocalStorageService._();

  static final LocalStorageService instance = LocalStorageService._();

  static const _keyLanguage = 'app_language';
  static const _keyDataCache = 'data_cache';
  static const _keyDataCacheBackup = 'data_cache_backup';
  static const _keyOrdersCache = 'orders_cache';
  static const _keyRestaurantInfo = 'restaurant_info';
  static const _keySessionState = 'session_state';
  static const _keyPrinterSettings = 'printer_settings';
  static const _fileDataCache = 'data_cache.json';
  static const _fileDataCacheBackup = 'data_cache_backup.json';

  SharedPreferences? _prefs;
  final CacheFileStore _fileStore = CacheFileStore();

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    await _fileStore.init();
  }

  bool get _ready => _prefs != null;

  Language? loadLanguage() {
    if (!_ready) return null;
    final code = _prefs!.getString(_keyLanguage);
    if (code == null || code.isEmpty) return null;
    return languageFromCode(code);
  }

  Future<void> saveLanguage(Language lang) async {
    if (!_ready) return;
    await _prefs!.setString(_keyLanguage, lang.code);
  }

  Future<AppDataSnapshot?> loadDataSnapshot() async {
    if (!_ready) return null;
    final payloads = <_SnapshotPayload>[];

    final fileRaw = await _fileStore.read(_fileDataCache);
    final fileBackupRaw = await _fileStore.read(_fileDataCacheBackup);
    final prefsRaw = _prefs!.getString(_keyDataCache);
    final prefsBackupRaw = _prefs!.getString(_keyDataCacheBackup);

    if (fileRaw != null && fileRaw.isNotEmpty) {
      final parsed = _parseSnapshotPayload(fileRaw);
      if (parsed != null) payloads.add(parsed);
    }
    if (fileBackupRaw != null && fileBackupRaw.isNotEmpty) {
      final parsed = _parseSnapshotPayload(fileBackupRaw);
      if (parsed != null) payloads.add(parsed);
    }
    if (prefsRaw != null && prefsRaw.isNotEmpty) {
      final parsed = _parseSnapshotPayload(prefsRaw);
      if (parsed != null) payloads.add(parsed);
    }
    if (prefsBackupRaw != null && prefsBackupRaw.isNotEmpty) {
      final parsed = _parseSnapshotPayload(prefsBackupRaw);
      if (parsed != null) payloads.add(parsed);
    }

    if (payloads.isEmpty) return null;

    final nonEmpty = payloads.where((p) => _hasItems(p.snapshot)).toList();
    final candidates = nonEmpty.isNotEmpty ? nonEmpty : payloads;
    candidates.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return candidates.first.snapshot;
  }

  Future<void> saveDataSnapshot(AppDataSnapshot snapshot) async {
    if (!_ready) return;
    final payload = _encodeSnapshotPayload(snapshot);
    try {
      await _prefs!.setString(_keyDataCache, payload);
    } catch (_) {}
    await _fileStore.write(_fileDataCache, payload);

    if (_hasItems(snapshot)) {
      try {
        await _prefs!.setString(_keyDataCacheBackup, payload);
      } catch (_) {}
      await _fileStore.write(_fileDataCacheBackup, payload);
    }
  }

  RestaurantInfo? loadRestaurantInfo() {
    if (!_ready) return null;
    final raw = _prefs!.getString(_keyRestaurantInfo);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return RestaurantInfo.fromMap(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveRestaurantInfo(RestaurantInfo info) async {
    if (!_ready) return;
    await _prefs!.setString(_keyRestaurantInfo, jsonEncode(info.toMap()));
  }

  PrinterSettings? loadPrinterSettings() {
    if (!_ready) return null;
    final raw = _prefs!.getString(_keyPrinterSettings);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return PrinterSettings.fromMap(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  Future<void> savePrinterSettings(PrinterSettings settings) async {
    if (!_ready) return;
    await _prefs!.setString(
      _keyPrinterSettings,
      jsonEncode(settings.toMap()),
    );
  }

  Map<String, dynamic>? loadSessionState() {
    if (!_ready) return null;
    final raw = _prefs!.getString(_keySessionState);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  Future<void> saveSessionState({
    required List<Map<String, dynamic>> cart,
    String? view,
    String? activeSectionId,
    String? selectedCategoryId,
  }) async {
    if (!_ready) return;
    final payload = <String, dynamic>{
      'cart': cart,
      if (view != null) 'view': view,
      if (activeSectionId != null) 'activeSectionId': activeSectionId,
      if (selectedCategoryId != null) 'selectedCategoryId': selectedCategoryId,
    };
    await _prefs!.setString(_keySessionState, jsonEncode(payload));
  }

  List<Order> loadOrders() {
    if (!_ready) return [];
    final raw = _prefs!.getString(_keyOrdersCache);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((entry) => Order.fromMap(Map<String, dynamic>.from(entry), isLocal: entry['isLocal'] == true))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveOrders(List<Order> orders) async {
    if (!_ready) return;
    final payload = jsonEncode(orders.map((order) => order.toMap()).toList());
    await _prefs!.setString(_keyOrdersCache, payload);
  }
}

class _SnapshotPayload {
  final AppDataSnapshot snapshot;
  final int savedAt;

  const _SnapshotPayload(this.snapshot, this.savedAt);
}

_SnapshotPayload? _parseSnapshotPayload(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map) {
      final map = Map<String, dynamic>.from(decoded);
      final dataValue = map['data'];
      final dataMap = dataValue is Map
          ? Map<String, dynamic>.from(dataValue)
          : Map<String, dynamic>.from(map);
      final savedAtValue = map['savedAt'];
      final savedAt = savedAtValue is num ? savedAtValue.toInt() : 0;
      return _SnapshotPayload(AppDataSnapshot.fromMap(dataMap), savedAt);
    }
  } catch (_) {}
  return null;
}

String _encodeSnapshotPayload(AppDataSnapshot snapshot) {
  final payload = {
    'schemaVersion': 1,
    'savedAt': DateTime.now().millisecondsSinceEpoch,
    'data': snapshot.toMap(),
  };
  return jsonEncode(payload);
}

bool _hasItems(AppDataSnapshot snapshot) {
  return snapshot.items.isNotEmpty &&
      snapshot.categories.isNotEmpty &&
      snapshot.sections.isNotEmpty;
}
