import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/seed_data.dart';
import '../data/translations.dart';
import '../models/models.dart';
import '../services/firebase_service.dart';
import '../services/image_cache_service.dart';
import '../services/local_storage_service.dart';

enum AppView {
  home,
  items,
  profiles,
  profileDetails,
  cart,
}

class AppState extends ChangeNotifier {
  Language _language = Language.ku;
  AppView _view = AppView.home;
  String? _activeSectionId;
  String? _selectedCategoryId;
  Profile? _selectedProfile;
  String _search = '';
  final List<CartLine> _cart = [];
  final LocalStorageService _storage = LocalStorageService.instance;
  RestaurantInfo _restaurantInfo = RestaurantInfo.empty();
  List<Order> _orders = [];
  bool _ordersLoading = false;

  List<Section> _sections = SeedData.sections();
  List<Category> _categories = SeedData.categories();
  List<MenuItem> _items = SeedData.items();
  List<Role> _roles = SeedData.roles();
  List<Profile> _profiles = SeedData.profiles();
  final Map<int, String> _itemSearchIndex = {};
  bool _loading = false;
  String? _error;
  final List<StreamSubscription> _liveSubscriptions = [];
  bool _liveSyncEnabled = false;
  bool _confirmingSections = false;
  bool _confirmingCategories = false;
  bool _confirmingItems = false;
  bool _confirmingRoles = false;
  bool _confirmingProfiles = false;
  bool _imageWarmInProgress = false;
  DateTime? _lastImageWarm;

  Language get language => _language;
  AppView get view => _view;
  String get search => _search;
  String? get activeSectionId =>
      _activeSectionId ?? (_sections.isNotEmpty ? _sections.first.id : null);
  String? get selectedCategoryId => _selectedCategoryId;
  Profile? get selectedProfile => _selectedProfile;
  bool get loading => _loading;
  String? get error => _error;
  bool get ordersLoading => _ordersLoading;

  Map<String, dynamic> get strings =>
      rawTranslations[_language] ?? rawTranslations[Language.en]!;
  Map<String, dynamic> stringsFor(Language lang) =>
      rawTranslations[lang] ?? rawTranslations[Language.en]!;
  Locale get locale => _language.locale;

  List<Section> get sections => _sections;
  List<Category> get categories => _categories;
  List<MenuItem> get items => _items;
  List<Role> get roles => _roles;
  List<Profile> get profiles => _profiles;
  List<Order> get orders => List.unmodifiable(_orders);
  RestaurantInfo get restaurantInfo => _restaurantInfo;

  String get restaurantName => _restaurantInfo.nameFor(
    language,
    strings['restaurantName'] as String? ?? '',
  );
  String get restaurantAddress =>
      _restaurantInfo.addressFor(language, strings['address'] as String? ?? '');
  String get restaurantPhone {
    final value = _restaurantInfo.phone.trim();
    return value.isNotEmpty ? value : strings['phone'] as String? ?? '';
  }

  String get restaurantSlogan =>
      _restaurantInfo.sloganFor(language, strings['slogan'] as String? ?? '');

  Future<void> init() async {
    _loading = true;
    notifyListeners();
    await _storage.init();
    final sessionState = _storage.loadSessionState();
    final storedLang = _storage.loadLanguage();
    if (storedLang != null) {
      _language = storedLang;
    }
    final storedInfo = _storage.loadRestaurantInfo();
    if (storedInfo != null) {
      _restaurantInfo = storedInfo;
    }
    final cachedData = await _storage.loadDataSnapshot();
    if (cachedData != null) {
      _applySnapshot(cachedData, allowEmpty: false);
      unawaited(_warmImageCache(force: true));
    }
    _orders = _storage.loadOrders();
    try {
      await FirebaseService.instance.init();
      await _loadRemoteData();
      await refreshOrders();
      _error = null;
    } catch (e) {
      _error = 'Using offline data: $e';
    } finally {
      _startLiveSync();
      _restoreSessionState(sessionState);
      _ensureSelection();
      _saveSession();
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshRemote() async {
    _loading = true;
    notifyListeners();
    try {
      await _loadRemoteData();
      _error = null;
    } catch (e) {
      _error = 'Sync failed: $e';
    } finally {
      _startLiveSync();
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshRemoteSilent() async {
    try {
      await _loadRemoteData();
      _error = null;
    } catch (_) {
      // Ignore sync failures when running silently/offline.
    } finally {
      _startLiveSync();
      notifyListeners();
    }
  }

  void _startLiveSync() {
    if (_liveSyncEnabled) return;
    final svc = FirebaseService.instance;
    if (!svc.isReady) return;
    _liveSyncEnabled = true;

    _liveSubscriptions.add(
      svc.watchSections().listen(_handleSectionsUpdate),
    );
    _liveSubscriptions.add(
      svc.watchCategories().listen(_handleCategoriesUpdate),
    );
    _liveSubscriptions.add(
      svc.watchItems().listen(_handleItemsUpdate),
    );
    _liveSubscriptions.add(
      svc.watchRoles().listen(_handleRolesUpdate),
    );
    _liveSubscriptions.add(
      svc.watchProfiles().listen(_handleProfilesUpdate),
    );
    _liveSubscriptions.add(
      svc.watchRestaurantInfo().listen((info) {
        if (info == null) return;
        _restaurantInfo = info;
        unawaited(_storage.saveRestaurantInfo(info));
        unawaited(_persistSnapshot());
        notifyListeners();
      }),
    );
    _liveSubscriptions.add(
      svc.watchOrders().listen((remoteOrders) {
        final localOrders = _orders.where((o) => o.isLocal).toList();
        _orders = _mergeOrders(remoteOrders, localOrders);
        unawaited(_storage.saveOrders(_orders));
        notifyListeners();
      }),
    );
  }

  void _finalizeLiveUpdate() {
    _sortData();
    _ensureSelection();
    _rebuildSearchIndex();
    unawaited(_persistSnapshot());
    unawaited(_warmImageCache());
    notifyListeners();
  }

  void _handleSectionsUpdate(List<Section> sections) {
    if (sections.isNotEmpty || _sections.isEmpty) {
      _sections = sections;
      _finalizeLiveUpdate();
      return;
    }
    unawaited(_confirmEmptySections());
  }

  void _handleCategoriesUpdate(List<Category> categories) {
    if (categories.isNotEmpty || _categories.isEmpty) {
      _categories = categories;
      _finalizeLiveUpdate();
      return;
    }
    unawaited(_confirmEmptyCategories());
  }

  void _handleItemsUpdate(List<MenuItem> items) {
    if (items.isNotEmpty || _items.isEmpty) {
      _items = items;
      _finalizeLiveUpdate();
      return;
    }
    unawaited(_confirmEmptyItems());
  }

  void _handleRolesUpdate(List<Role> roles) {
    if (roles.isNotEmpty || _roles.isEmpty) {
      _roles = roles;
      _finalizeLiveUpdate();
      return;
    }
    unawaited(_confirmEmptyRoles());
  }

  void _handleProfilesUpdate(List<Profile> profiles) {
    if (profiles.isNotEmpty || _profiles.isEmpty) {
      _profiles = profiles;
      _finalizeLiveUpdate();
      return;
    }
    unawaited(_confirmEmptyProfiles());
  }

  Future<void> _confirmEmptySections() async {
    if (_confirmingSections) return;
    _confirmingSections = true;
    try {
      final latest = await FirebaseService.instance.fetchSections(
        serverOnly: true,
      );
      _sections = latest;
      _finalizeLiveUpdate();
    } catch (_) {
      // Keep local cache when the server can't be reached.
    } finally {
      _confirmingSections = false;
    }
  }

  Future<void> _confirmEmptyCategories() async {
    if (_confirmingCategories) return;
    _confirmingCategories = true;
    try {
      final latest = await FirebaseService.instance.fetchCategories(
        serverOnly: true,
      );
      _categories = latest;
      _finalizeLiveUpdate();
    } catch (_) {
      // Keep local cache when the server can't be reached.
    } finally {
      _confirmingCategories = false;
    }
  }

  Future<void> _confirmEmptyItems() async {
    if (_confirmingItems) return;
    _confirmingItems = true;
    try {
      final latest = await FirebaseService.instance.fetchItems(
        serverOnly: true,
      );
      _items = latest;
      _finalizeLiveUpdate();
    } catch (_) {
      // Keep local cache when the server can't be reached.
    } finally {
      _confirmingItems = false;
    }
  }

  Future<void> _confirmEmptyRoles() async {
    if (_confirmingRoles) return;
    _confirmingRoles = true;
    try {
      final latest = await FirebaseService.instance.fetchRoles(
        serverOnly: true,
      );
      _roles = latest;
      _finalizeLiveUpdate();
    } catch (_) {
      // Keep local cache when the server can't be reached.
    } finally {
      _confirmingRoles = false;
    }
  }

  Future<void> _confirmEmptyProfiles() async {
    if (_confirmingProfiles) return;
    _confirmingProfiles = true;
    try {
      final latest = await FirebaseService.instance.fetchProfiles(
        serverOnly: true,
      );
      _profiles = latest;
      _finalizeLiveUpdate();
    } catch (_) {
      // Keep local cache when the server can't be reached.
    } finally {
      _confirmingProfiles = false;
    }
  }

  Future<void> _loadRemoteData() async {
    final svc = FirebaseService.instance;
    final sections = await svc.fetchSections();
    final categories = await svc.fetchCategories();
    final items = await svc.fetchItems();
    final roles = await svc.fetchRoles();
    final profiles = await svc.fetchProfiles();
    final restaurantInfo = await svc.fetchRestaurantInfo();

    if (sections.isNotEmpty) _sections = sections;
    if (categories.isNotEmpty) _categories = categories;
    if (items.isNotEmpty) _items = items;
    if (roles.isNotEmpty) _roles = roles;
    if (profiles.isNotEmpty) _profiles = profiles;
    if (restaurantInfo != null) _restaurantInfo = restaurantInfo;

    _sortData();
    _ensureSelection();
    _rebuildSearchIndex();
    await _persistSnapshot();
    unawaited(_warmImageCache(force: true));
  }

  List<String> _collectImageUrls() {
    final images = <String>{};
    for (final item in _items) {
      if (item.image.isNotEmpty) images.add(item.image);
    }
    for (final category in _categories) {
      if (category.image.isNotEmpty) images.add(category.image);
    }
    for (final section in _sections) {
      if (section.image.isNotEmpty) images.add(section.image);
    }
    for (final profile in _profiles) {
      if (profile.image.isNotEmpty) images.add(profile.image);
    }
    return images.toList();
  }

  Future<void> _warmImageCache({bool force = false}) async {
    if (_imageWarmInProgress) return;
    if (!force &&
        _lastImageWarm != null &&
        DateTime.now().difference(_lastImageWarm!) <
            const Duration(minutes: 2)) {
      return;
    }
    _imageWarmInProgress = true;
    _lastImageWarm = DateTime.now();
    try {
      final urls = _collectImageUrls();
      if (urls.isNotEmpty) {
        await ImageCacheService.instance.prefetchAll(urls);
      }
    } finally {
      _imageWarmInProgress = false;
    }
  }

  void _ensureSelection() {
    if (_activeSectionId != null &&
        _sections.every((s) => s.id != _activeSectionId)) {
      _activeSectionId = null;
    }
    if (_selectedCategoryId != null &&
        _categories.every((c) => c.id != _selectedCategoryId)) {
      _selectedCategoryId = null;
    }
    if (_activeSectionId == null && _sections.isNotEmpty) {
      _activeSectionId = _sections.first.id;
    }
  }

  void _sortData() {
    _sections.sort((a, b) {
      final aRank = _sectionRank(a);
      final bRank = _sectionRank(b);
      if (aRank != bRank) return aRank.compareTo(bRank);
      final order = a.order.compareTo(b.order);
      if (order != 0) return order;
      return a.id.compareTo(b.id);
    });
    _categories.sort((a, b) {
      final order = a.order.compareTo(b.order);
      if (order != 0) return order;
      return a.id.compareTo(b.id);
    });
    _roles.sort((a, b) {
      final order = a.order.compareTo(b.order);
      if (order != 0) return order;
      return a.id.compareTo(b.id);
    });
    _profiles.sort((a, b) {
      final order = a.order.compareTo(b.order);
      if (order != 0) return order;
      return a.id.compareTo(b.id);
    });
  }

  int _sectionRank(Section section) {
    if (section.id == 'main') return 0;
    if (section.id == 'sweets') return 1;
    return 2;
  }

  AppDataSnapshot _snapshot() {
    return AppDataSnapshot(
      sections: _sections,
      categories: _categories,
      items: _items,
      roles: _roles,
      profiles: _profiles,
      restaurantInfo: _restaurantInfo,
    );
  }

  Future<void> _persistSnapshot() async {
    await _storage.saveDataSnapshot(_snapshot());
  }

  void _applySnapshot(AppDataSnapshot snapshot, {bool allowEmpty = true}) {
    if (allowEmpty || snapshot.sections.isNotEmpty) {
      _sections = snapshot.sections;
    }
    if (allowEmpty || snapshot.categories.isNotEmpty) {
      _categories = snapshot.categories;
    }
    if (allowEmpty || snapshot.items.isNotEmpty) {
      _items = snapshot.items;
    }
    if (allowEmpty || snapshot.roles.isNotEmpty) {
      _roles = snapshot.roles;
    }
    if (allowEmpty || snapshot.profiles.isNotEmpty) {
      _profiles = snapshot.profiles;
    }
    if (snapshot.restaurantInfo != null) {
      _restaurantInfo = snapshot.restaurantInfo!;
    }
    _sortData();
    _ensureSelection();
    _rebuildSearchIndex();
  }

  void _restoreSessionState(Map<String, dynamic>? session) {
    if (session == null) return;

    // restore cart
    _cart.clear();
    final rawCart = session['cart'];
    if (rawCart is List) {
      for (final entry in rawCart) {
        if (entry is! Map) continue;
        final map = Map<String, dynamic>.from(entry);
        final itemId = (map['id'] ?? map['itemId']) as num?;
        final qtyValue = map['quantity'] ?? map['qty'];
        if (itemId == null || qtyValue == null) continue;
        final quantity = (qtyValue as num?)?.toInt() ?? 0;
        if (quantity <= 0) continue;
        final targetId = itemId.toInt();
        final match = _items.where((i) => i.id == targetId).toList();
        if (match.isEmpty) continue;
        _cart.add(CartLine(item: match.first, quantity: quantity));
      }
    }

    final storedView = session['view'];
    if (storedView is String && storedView.isNotEmpty) {
      final parsed = AppView.values.firstWhere(
        (v) => v.name == storedView,
        orElse: () => AppView.home,
      );
      _view = parsed;
    }

    final sectionId = session['activeSectionId'];
    if (sectionId is String && sectionId.isNotEmpty) {
      _activeSectionId = sectionId;
    }

    final categoryId = session['selectedCategoryId'];
    if (categoryId is String && categoryId.isNotEmpty) {
      _selectedCategoryId = categoryId;
    }
  }

  void _saveSession() {
    final cartPayload = _cart
        .map((line) => {'id': line.item.id, 'quantity': line.quantity})
        .toList();
    unawaited(
      _storage.saveSessionState(
        cart: cartPayload,
        view: _view.name,
        activeSectionId: _activeSectionId,
        selectedCategoryId: _selectedCategoryId,
      ),
    );
  }

  @override
  void dispose() {
    for (final sub in _liveSubscriptions) {
      unawaited(sub.cancel());
    }
    super.dispose();
  }

  void setLanguage(Language lang) {
    _language = lang;
    _storage.saveLanguage(lang);
    notifyListeners();
  }

  void setSearch(String value) {
    _search = value;
    notifyListeners();
  }

  void selectSection(String sectionId) {
    _activeSectionId = sectionId;
    _selectedCategoryId = null;
    _view = AppView.home;
    _saveSession();
    notifyListeners();
  }

  void selectCategory(String categoryId) {
    _selectedCategoryId = categoryId;
    _view = AppView.items;
    _saveSession();
    notifyListeners();
  }

  void goHome() {
    _view = AppView.home;
    _selectedCategoryId = null;
    _saveSession();
    notifyListeners();
  }

  void goProfiles() {
    _view = AppView.profiles;
    _saveSession();
    notifyListeners();
  }

  void openProfile(Profile profile) {
    _selectedProfile = profile;
    _view = AppView.profileDetails;
    _saveSession();
    notifyListeners();
  }

  void goCart() {
    _view = AppView.cart;
    _saveSession();
    notifyListeners();
  }

  void back() {
    if (_view == AppView.cart) {
      _view = _selectedCategoryId != null ? AppView.items : AppView.home;
    } else {
      _view = AppView.home;
      _selectedCategoryId = null;
    }
    _saveSession();
    notifyListeners();
  }

  List<Category> get visibleCategories {
    final sectionId = activeSectionId;
    return categories
        .where((c) => c.sectionId == sectionId && c.isActive)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
  }

  List<MenuItem> get visibleItems {
    final query = _normalizeSearch(_search);
    final filtered = items.where((item) {
      if (_selectedCategoryId != null &&
          item.categoryId != _selectedCategoryId) {
        return false;
      }
      if (query.isEmpty) return true;
      final haystack = _itemSearchIndex[item.id] ?? '';
      if (haystack.isEmpty) return false;
      if (query.length <= 1) {
        final parts = haystack.split(' ');
        for (final part in parts) {
          if (part.startsWith(query)) return true;
        }
        return false;
      }
      return haystack.contains(query);
    }).toList();
    final categoryOrders = {
      for (final category in _categories) category.id: category.order,
    };
    filtered.sort((a, b) {
      final aCat = categoryOrders[a.categoryId] ?? 0;
      final bCat = categoryOrders[b.categoryId] ?? 0;
      final catOrder = aCat.compareTo(bCat);
      if (catOrder != 0) return catOrder;
      final order = a.order.compareTo(b.order);
      if (order != 0) return order;
      return a.id.compareTo(b.id);
    });
    return filtered;
  }

  Category? get currentCategory => _selectedCategoryId == null
      ? null
      : categories.firstWhere(
          (c) => c.id == _selectedCategoryId,
          orElse: () => categories.first,
        );

  List<CartLine> get cart => List.unmodifiable(_cart);
  int get cartCount => _cart.fold(0, (sum, l) => sum + l.quantity);
  double get cartTotal => _cart.fold(0, (sum, l) => sum + l.total);

  String _numberLocale(Language lang) {
    // intl doesn't ship Kurdish locale; fall back to English patterns.
    if (lang == Language.ku) return 'en';
    return lang.code;
  }

  String formatCurrency(num value) {
    final formatter = NumberFormat.decimalPattern(_numberLocale(language));
    return formatter.format(value);
  }

  String formatOrderTime(int epochMillis) {
    if (epochMillis <= 0) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('yyyy-MM-dd HH:mm').format(date);
  }

  void addToCart(MenuItem item) {
    final index = _cart.indexWhere((line) => line.item.id == item.id);
    if (index == -1) {
      _cart.add(CartLine(item: item, quantity: 1));
    } else {
      final updated = _cart[index].copyWith(
        quantity: _cart[index].quantity + 1,
      );
      _cart[index] = updated;
    }
    _saveSession();
    notifyListeners();
  }

  void removeFromCart(MenuItem item) {
    final index = _cart.indexWhere((line) => line.item.id == item.id);
    if (index == -1) return;
    final current = _cart[index];
    if (current.quantity <= 1) {
      _cart.removeAt(index);
    } else {
      _cart[index] = current.copyWith(quantity: current.quantity - 1);
    }
    _saveSession();
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    _saveSession();
    notifyListeners();
  }

  Future<void> upsertItem(MenuItem item) async {
    final index = _items.indexWhere((i) => i.id == item.id);
    if (index == -1) {
      _items.add(item);
    } else {
      _items[index] = item;
    }
    _rebuildSearchIndex();
    await _persistSnapshot();
    notifyListeners();
  }

  Future<void> removeItem(int itemId) async {
    _items.removeWhere((item) => item.id == itemId);
    _rebuildSearchIndex();
    await _persistSnapshot();
    notifyListeners();
  }

  void _rebuildSearchIndex() {
    _itemSearchIndex.clear();
    for (final item in _items) {
      final buffer = StringBuffer();
      for (final translation in item.translations.values) {
        final name = translation.name.trim();
        if (name.isNotEmpty) buffer.write(' $name');
      }
      final fallback = item.name(Language.en).trim();
      if (fallback.isNotEmpty) buffer.write(' $fallback');
      final normalized = _normalizeSearch(buffer.toString());
      if (normalized.isNotEmpty) {
        _itemSearchIndex[item.id] = normalized;
      }
    }
  }

  static final RegExp _searchDiacritics = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u06D6-\u06ED]',
  );
  static const Map<String, String> _searchCharMap = {
    'ك': 'ک',
    'ي': 'ی',
    'ى': 'ی',
    'ئ': 'ی',
    'ؤ': 'و',
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ة': 'ه',
    'ۀ': 'ه',
    'ھ': 'ه',
    'ـ': '',
    '\u200c': '',
    '\u200f': '',
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
  };

  String _normalizeSearch(String input) {
    var value = input.trim().toLowerCase();
    if (value.isEmpty) return '';
    value = value.replaceAll(_searchDiacritics, '');
    _searchCharMap.forEach((key, replacement) {
      value = value.replaceAll(key, replacement);
    });
    value = value.replaceAll(
      RegExp(r'[^a-z0-9\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]+'),
      ' ',
    );
    value = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    return value;
  }

  Future<void> addCategory(Category category) async {
    _categories.add(category);
    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    notifyListeners();
  }

  Future<void> removeCategory(String categoryId) async {
    _categories.removeWhere((category) => category.id == categoryId);
    if (_selectedCategoryId == categoryId) {
      _selectedCategoryId = null;
      _view = AppView.home;
    }
    await _persistSnapshot();
    _saveSession();
    notifyListeners();
  }

  Future<void> addSection(Section section) async {
    _sections.add(section);
    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    _saveSession();
    notifyListeners();
  }

  Future<void> updateSection(Section section) async {
    final index = _sections.indexWhere((s) => s.id == section.id);
    if (index == -1) return;
    _sections[index] = section;
    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    _saveSession();
    notifyListeners();
  }

  Future<void> removeSection(String sectionId) async {
    _sections.removeWhere((section) => section.id == sectionId);
    if (_activeSectionId == sectionId) {
      _activeSectionId = _sections.isNotEmpty ? _sections.first.id : null;
      _selectedCategoryId = null;
      _view = AppView.home;
    }
    await _persistSnapshot();
    _saveSession();
    notifyListeners();
  }

  Future<int> addSampleSections() async {
    final existing = _sections.map((s) => s.id).toSet();
    final samples = SeedData.sections();
    final toAdd = samples.where((s) => !existing.contains(s.id)).toList();
    if (toAdd.isEmpty) return 0;
    _sections.addAll(toAdd);
    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    _saveSession();
    notifyListeners();
    final svc = FirebaseService.instance;
    if (svc.isReady) {
      for (final section in toAdd) {
        await svc.addSection(section);
      }
    }
    return toAdd.length;
  }

  Future<int> addSampleCategories() async {
    await addSampleSections();
    final existing = _categories.map((c) => c.id).toSet();
    final samples = SeedData.categories();
    final sectionIds = _sections.map((s) => s.id).toSet();
    final toAdd = samples
        .where(
          (c) =>
              !existing.contains(c.id) && sectionIds.contains(c.sectionId),
        )
        .toList();
    if (toAdd.isEmpty) return 0;
    _categories.addAll(toAdd);
    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    _saveSession();
    notifyListeners();
    final svc = FirebaseService.instance;
    if (svc.isReady) {
      for (final category in toAdd) {
        await svc.addCategory(category);
      }
    }
    return toAdd.length;
  }

  Future<int> addSampleItems() async {
    await addSampleCategories();
    final existing = _items.map((i) => i.id).toSet();
    final samples = SeedData.items();
    final categoryIds = _categories.map((c) => c.id).toSet();
    final toAdd = samples
        .where(
          (i) =>
              !existing.contains(i.id) && categoryIds.contains(i.categoryId),
        )
        .toList();
    if (toAdd.isEmpty) return 0;
    _items.addAll(toAdd);
    await _persistSnapshot();
    _saveSession();
    notifyListeners();
    final svc = FirebaseService.instance;
    if (svc.isReady) {
      for (final item in toAdd) {
        await svc.addItem(item);
      }
    }
    return toAdd.length;
  }

  Future<void> addRole(Role role) async {
    _roles.add(role);
    _sortData();
    await _persistSnapshot();
    notifyListeners();
  }

  Future<void> updateRole(Role role) async {
    final index = _roles.indexWhere((r) => r.id == role.id);
    if (index != -1) {
      _roles[index] = role;
      _sortData();
      await _persistSnapshot();
      notifyListeners();
    }
  }

  Future<void> removeRole(String roleId) async {
    _roles.removeWhere((r) => r.id == roleId);
    if (_roles.isNotEmpty) {
      final fallbackRole = _roles.first.id;
      _profiles = _profiles
          .map((p) => p.role == roleId ? p.copyWith(role: fallbackRole) : p)
          .toList();
    } else {
      _profiles = _profiles
          .map((p) => p.role == roleId ? p.copyWith(role: '') : p)
          .toList();
    }
    _sortData();
    await _persistSnapshot();
    notifyListeners();
  }

  Future<void> addProfile(Profile profile) async {
    _profiles.add(profile);
    _sortData();
    await _persistSnapshot();
    notifyListeners();
  }

  Future<void> updateProfile(Profile profile) async {
    final index = _profiles.indexWhere((p) => p.id == profile.id);
    if (index != -1) {
      _profiles[index] = profile;
      _sortData();
      await _persistSnapshot();
      notifyListeners();
    }
  }

  Future<void> removeProfile(String profileId) async {
    _profiles.removeWhere((p) => p.id == profileId);
    await _persistSnapshot();
    notifyListeners();
  }

  void placeOrder() {
    if (_cart.isEmpty) return;
    final createdAt = DateTime.now().millisecondsSinceEpoch;
    final order = Order(
      id: 'local_$createdAt',
      items: _cart
          .map(
            (line) => OrderLine(itemId: line.item.id, quantity: line.quantity),
          )
          .toList(),
      total: cartTotal,
      createdAt: createdAt,
      status: 'new',
      isLocal: true,
    );
    _orders.insert(0, order);
    _storage.saveOrders(_orders);
    FirebaseService.instance
        .placeOrder(order)
        .then((remoteId) {
          if (remoteId == null) return;
          final index = _orders.indexWhere((o) => o.id == order.id);
          if (index != -1) {
            _orders[index] = _orders[index].copyWith(
              id: remoteId,
              isLocal: false,
            );
            _storage.saveOrders(_orders);
            notifyListeners();
          }
        })
        .catchError((_) {});
    _cart.clear();
    _view = AppView.home;
    _saveSession();
    notifyListeners();
  }

  Future<void> refreshOrders() async {
    _ordersLoading = true;
    notifyListeners();
    try {
      final svc = FirebaseService.instance;
      if (!svc.isReady) {
        _error = 'Orders unavailable offline';
        return;
      }
      final remoteOrders = await svc.fetchOrders();
      final localOrders = _orders.where((o) => o.isLocal).toList();
      _orders = _mergeOrders(remoteOrders, localOrders);
      await _storage.saveOrders(_orders);
      _error = null;
    } catch (e) {
      _error = 'Orders sync failed: $e';
    } finally {
      _ordersLoading = false;
      notifyListeners();
    }
  }

  List<Order> _mergeOrders(List<Order> remoteOrders, List<Order> localOrders) {
    final merged = <String, Order>{};
    for (final order in localOrders) {
      merged[order.id] = order;
    }
    for (final order in remoteOrders) {
      merged[order.id] = order;
    }
    final result = merged.values.toList();
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<void> updateOrderStatus(Order order, String status) async {
    final index = _orders.indexWhere((o) => o.id == order.id);
    if (index == -1) return;
    _orders[index] = _orders[index].copyWith(status: status);
    notifyListeners();
    await _storage.saveOrders(_orders);
    if (!order.isLocal) {
      try {
        await FirebaseService.instance.updateOrderStatus(order.id, status);
      } catch (e) {
        _error = 'Order update failed: $e';
        notifyListeners();
      }
    }
  }

  Future<void> updateRestaurantInfo(RestaurantInfo info) async {
    _restaurantInfo = info;
    await _storage.saveRestaurantInfo(info);
    await _persistSnapshot();
    final svc = FirebaseService.instance;
    if (svc.isReady) {
      try {
        await svc.upsertRestaurantInfo(info);
      } catch (_) {
        // ignore remote update failures
      }
    }
    notifyListeners();
  }

  String exportDataJson() {
    final payload = {
      'schemaVersion': 1,
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'data': _snapshot().toMap(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importDataJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw FormatException('Invalid backup format');
    }
    final dataValue = decoded['data'];
    final dataMap = dataValue is Map
        ? Map<String, dynamic>.from(dataValue)
        : Map<String, dynamic>.from(decoded);
    final snapshot = AppDataSnapshot.fromMap(dataMap);
    _applySnapshot(snapshot);
    await _persistSnapshot();
    if (snapshot.restaurantInfo != null) {
      await _storage.saveRestaurantInfo(_restaurantInfo);
    }
    notifyListeners();
  }

}
