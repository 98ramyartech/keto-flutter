import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

class LocalStorageService {
  LocalStorageService._();

  static final LocalStorageService instance = LocalStorageService._();

  static const _keyLanguage = 'app_language';
  static const _keyDataCache = 'data_cache';
  static const _keyOrdersCache = 'orders_cache';
  static const _keyRestaurantInfo = 'restaurant_info';
  static const _keySessionState = 'session_state';
  static const _keyAdminLoggedIn = 'admin_logged_in';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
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

  AppDataSnapshot? loadDataSnapshot() {
    if (!_ready) return null;
    final raw = _prefs!.getString(_keyDataCache);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return AppDataSnapshot.fromMap(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveDataSnapshot(AppDataSnapshot snapshot) async {
    if (!_ready) return;
    final payload = jsonEncode(snapshot.toMap());
    await _prefs!.setString(_keyDataCache, payload);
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
            .map(
              (entry) => Order.fromMap(
                Map<String, dynamic>.from(entry),
                isLocal: entry['isLocal'] == true,
              ),
            )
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

  bool loadAdminState() {
    if (!_ready) return false;
    return _prefs!.getBool(_keyAdminLoggedIn) ?? false;
  }

  Future<void> saveAdminState(bool isAdmin) async {
    if (!_ready) return;
    await _prefs!.setBool(_keyAdminLoggedIn, isAdmin);
  }
}
