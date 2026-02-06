import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/seed_data.dart';
import '../data/translations.dart';
import '../models/models.dart';
import '../models/admin_models.dart';
import '../services/firebase_service.dart';
import '../services/local_storage_service.dart';

enum AppView {
  home,
  items,
  profiles,
  profileDetails,
  cart,
  adminLogin,
  adminDashboard,
}

enum AdminView {
  home,
  sections,
  categories,
  items,
  upload,
  settings,
  media,
  profiles,
  orders,
}

class AppState extends ChangeNotifier {
  Language _language = Language.ku;
  AppView _view = AppView.home;
  AdminView _adminView = AdminView.home;
  bool _isAdmin = true; // Always admin by default
  String? _activeSectionId;
  String? _selectedCategoryId;
  String? _adminItemsCategoryId;
  Profile? _selectedProfile;
  String _search = '';
  final List<CartLine> _cart = [];
  final LocalStorageService _storage = LocalStorageService.instance;
  RestaurantInfo _restaurantInfo = RestaurantInfo.empty();
  List<Order> _orders = [];
  bool _ordersLoading = false;
  final List<StreamSubscription> _liveSubscriptions = [];
  bool _liveSyncEnabled = false;
  bool _confirmingSections = false;
  bool _confirmingCategories = false;
  bool _confirmingItems = false;
  bool _confirmingRoles = false;
  bool _confirmingProfiles = false;

  List<Section> _sections = SeedData.sections();
  List<Category> _categories = SeedData.categories();
  List<MenuItem> _items = SeedData.items();
  List<Role> _roles = SeedData.roles();
  List<Profile> _profiles = SeedData.profiles();
  bool _loading = false;
  String? _error;
  // Admin config and permissions
  AdminConfig _adminConfig = const AdminConfig();
  Map<String, AdminRoleConfig> _roleConfigs = {};
  Profile? _currentAdminProfile;
  final List<ChangeLogEntry> _changeLogs = [];

  Language get language => _language;
  AppView get view => _view;
  AdminView get adminView => _adminView;
  bool get isAdmin => _isAdmin;
  String get search => _search;
  String? get activeSectionId => _activeSectionId ?? sections.first.id;
  String? get selectedCategoryId => _selectedCategoryId;
  String? get adminItemsCategoryId => _adminItemsCategoryId;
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
  AdminConfig get adminConfig => _adminConfig;
  Map<String, AdminRoleConfig> get roleConfigs => _roleConfigs;
  Profile? get currentAdminProfile => _currentAdminProfile;
  List<ChangeLogEntry> get changeLogs => List.unmodifiable(_changeLogs);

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
    final cachedData = _storage.loadDataSnapshot();
    if (cachedData != null) {
      _applySnapshot(cachedData, allowEmpty: false);
    }
    _orders = _storage.loadOrders();
    try {
      await FirebaseService.instance.init();
      await _loadRemoteData();
      await _ensureSeedMenuData();
      await refreshOrders();
      _error = null;
    } catch (e) {
      _error = 'Using offline data: $e';
    } finally {
      _restoreSessionState(sessionState);

      // FORCE ADMIN STATE
      _isAdmin = true;
      _view = AppView.adminDashboard;

      // Ensure we have a profile to avoid null errors
      _currentAdminProfile ??= _profiles.isNotEmpty
          ? _profiles.first
          : Profile(
              id: 'admin_local',
              role: 'owner',
              name: 'Admin',
              translations: const {},
              descriptions: const {},
              socials: const {},
            );

      _ensureSelection();
      _startLiveSync();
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
      await _ensureSeedMenuData();
      _error = null;
    } catch (e) {
      _error = 'Sync failed: $e';
    } finally {
      _startLiveSync();
      _loading = false;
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
    _liveSubscriptions.add(
      svc.watchAdminConfig().listen((config) {
        if (config == null) return;
        _adminConfig = config;
        notifyListeners();
      }),
    );
    _liveSubscriptions.add(
      svc.watchAdminRoleConfigs().listen((configs) {
        if (configs.isEmpty) return;
        _roleConfigs = {for (final cfg in configs) cfg.roleId: cfg};
        notifyListeners();
      }),
    );
    _liveSubscriptions.add(
      svc.watchChangeLogs().listen((logs) {
        _changeLogs
          ..clear()
          ..addAll(logs);
        notifyListeners();
      }),
    );
  }

  void _finalizeLiveUpdate() {
    _sortData();
    _ensureSelection();
    unawaited(_persistSnapshot());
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
      // keep local cache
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
      // keep local cache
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
      // keep local cache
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
      // keep local cache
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
      // keep local cache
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
    final adminConfig = await svc.fetchAdminConfig();
    final roleConfigs = await svc.fetchAdminRoleConfigs();
    final logs = await svc.fetchChangeLogs();
    final restaurantInfo = await svc.fetchRestaurantInfo();

    if (sections.isNotEmpty) _sections = sections;
    if (categories.isNotEmpty) _categories = categories;
    if (items.isNotEmpty) _items = items;
    if (roles.isNotEmpty) _roles = roles;
    if (profiles.isNotEmpty) _profiles = profiles;
    if (adminConfig != null) _adminConfig = adminConfig;
    if (roleConfigs.isNotEmpty) {
      _roleConfigs = {for (final cfg in roleConfigs) cfg.roleId: cfg};
    }
    _changeLogs
      ..clear()
      ..addAll(logs);
    if (restaurantInfo != null) _restaurantInfo = restaurantInfo;

    _sortData();
    _ensureSelection();
    await _persistSnapshot();
  }

  Future<void> _ensureSeedMenuData() async {
    final seedSections = SeedData.sections();
    final seedCategories = SeedData.categories();

    final existingSectionIds = _sections.map((s) => s.id).toSet();
    final existingCategoryIds = _categories.map((c) => c.id).toSet();

    final missingSections = seedSections
        .where((section) => !existingSectionIds.contains(section.id))
        .toList();
    final missingCategories = seedCategories
        .where((category) => !existingCategoryIds.contains(category.id))
        .toList();

    if (missingSections.isEmpty && missingCategories.isEmpty) return;

    if (missingSections.isNotEmpty) {
      _sections.addAll(missingSections);
    }

    if (missingCategories.isNotEmpty) {
      final availableSectionIds =
          _sections.map((section) => section.id).toSet();
      final eligible = missingCategories
          .where((category) => availableSectionIds.contains(category.sectionId))
          .toList();
      if (eligible.isNotEmpty) {
        _categories.addAll(eligible);
      }
    }

    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    notifyListeners();

    final svc = FirebaseService.instance;
    final ready = await svc.ensureReady();
    if (!ready) return;
    for (final section in missingSections) {
      await svc.addSection(section);
    }
    final sectionIds = _sections.map((section) => section.id).toSet();
    for (final category in missingCategories) {
      if (sectionIds.contains(category.sectionId)) {
        await svc.addCategory(category);
      }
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
    if (_adminItemsCategoryId != null &&
        _categories.every((c) => c.id != _adminItemsCategoryId)) {
      _adminItemsCategoryId = null;
    }
    if (_activeSectionId == null && _sections.isNotEmpty) {
      _activeSectionId = _sections.first.id;
    }
  }

  void _sortData() {
    _sections.sort((a, b) {
      final order = a.order.compareTo(b.order);
      if (order != 0) return order;
      return a.id.compareTo(b.id);
    });
    _categories.sort((a, b) {
      final order = a.order.compareTo(b.order);
      if (order != 0) return order;
      return a.id.compareTo(b.id);
    });
    _sortItems();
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

  void _sortItems() {
    final categoryOrders = {
      for (final category in _categories) category.id: category.order,
    };
    _items.sort((a, b) {
      final aCat = categoryOrders[a.categoryId] ?? 0;
      final bCat = categoryOrders[b.categoryId] ?? 0;
      final catOrder = aCat.compareTo(bCat);
      if (catOrder != 0) return catOrder;
      final order = a.order.compareTo(b.order);
      if (order != 0) return order;
      return a.id.compareTo(b.id);
    });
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

  int nextSectionOrder() => _nextOrder(_sections.map((s) => s.order));

  int nextCategoryOrder(String sectionId) => _nextOrder(
        _categories
            .where((category) => category.sectionId == sectionId)
            .map((category) => category.order),
      );

  int nextItemOrder(String categoryId) => _nextOrder(
        _items
            .where((item) => item.categoryId == categoryId)
            .map((item) => item.order),
      );

  int nextRoleOrder() => _nextOrder(_roles.map((role) => role.order));

  int nextProfileOrder() =>
      _nextOrder(_profiles.map((profile) => profile.order));

  int _nextOrder(Iterable<int> values) {
    var maxValue = -1;
    for (final value in values) {
      if (value > maxValue) maxValue = value;
    }
    return maxValue + 1;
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
      if (parsed != AppView.adminDashboard && parsed != AppView.adminLogin) {
        _view = parsed;
      }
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
        view: _isAdmin ? AppView.home.name : _view.name,
        activeSectionId: _activeSectionId,
        selectedCategoryId: _selectedCategoryId,
      ),
    );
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
    final query = _search.trim().toLowerCase();
    final filtered = items.where((item) {
      if (_selectedCategoryId != null &&
          item.categoryId != _selectedCategoryId) {
        return false;
      }
      if (query.isEmpty) return true;
      return item.name(_language).toLowerCase().contains(query);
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
    final before = index == -1 ? null : _items[index].toMap();
    final previous = index == -1 ? null : _items[index];
    if (previous != null && previous.categoryId != item.categoryId) {
      item = item.copyWith(order: nextItemOrder(item.categoryId));
    }
    if (index == -1) {
      _items.add(item);
    } else {
      _items[index] = item;
    }
    _sortItems();
    await _persistSnapshot();
    await _logChange(
      entityType: 'menuItem',
      entityId: item.id.toString(),
      action: index == -1 ? 'create' : 'update',
      before: before,
      after: item.toMap(),
    );
    notifyListeners();
  }

  Future<void> removeItem(int itemId) async {
    final existing = _items.where((item) => item.id == itemId).toList();
    if (existing.isEmpty) return;
    final before = existing.first.toMap();
    _items.removeWhere((item) => item.id == itemId);
    _sortItems();
    await _persistSnapshot();
    await _logChange(
      entityType: 'menuItem',
      entityId: itemId.toString(),
      action: 'delete',
      before: before,
      after: null,
    );
    notifyListeners();
  }

  Future<void> addCategory(Category category) async {
    _categories.add(category);
    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    await _logChange(
      entityType: 'category',
      entityId: category.id,
      action: 'create',
      before: null,
      after: category.toMap(),
    );
    notifyListeners();
  }

  Future<void> updateCategory(Category category) async {
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index == -1) return;
    final before = _categories[index].toMap();
    final previous = _categories[index];
    if (previous.sectionId != category.sectionId) {
      category = category.copyWith(
        order: nextCategoryOrder(category.sectionId),
      );
    } else {
      category = category.copyWith(order: previous.order);
    }
    _categories[index] = category;
    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    await _logChange(
      entityType: 'category',
      entityId: category.id,
      action: 'update',
      before: before,
      after: category.toMap(),
    );
    notifyListeners();
  }

  Future<void> removeCategory(String categoryId) async {
    final existing = _categories
        .where((category) => category.id == categoryId)
        .toList();
    if (existing.isEmpty) return;
    final before = existing.first.toMap();
    _categories.removeWhere((category) => category.id == categoryId);
    if (_selectedCategoryId == categoryId) {
      _selectedCategoryId = null;
      _view = AppView.home;
    }
    await _persistSnapshot();
    await _logChange(
      entityType: 'category',
      entityId: categoryId,
      action: 'delete',
      before: before,
      after: null,
    );
    _saveSession();
    notifyListeners();
  }

  Future<void> addSection(Section section) async {
    _sections.add(section);
    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    await _logChange(
      entityType: 'section',
      entityId: section.id,
      action: 'create',
      before: null,
      after: section.toMap(),
    );
    _saveSession();
    notifyListeners();
  }

  Future<void> updateSection(Section section) async {
    final index = _sections.indexWhere((s) => s.id == section.id);
    if (index == -1) return;
    final before = _sections[index].toMap();
    _sections[index] = section;
    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    await _logChange(
      entityType: 'section',
      entityId: section.id,
      action: 'update',
      before: before,
      after: section.toMap(),
    );
    _saveSession();
    notifyListeners();
  }

  Future<void> removeSection(String sectionId) async {
    final existing = _sections
        .where((section) => section.id == sectionId)
        .toList();
    if (existing.isEmpty) return;
    final before = existing.first.toMap();
    _sections.removeWhere((section) => section.id == sectionId);
    if (_activeSectionId == sectionId) {
      _activeSectionId = _sections.isNotEmpty ? _sections.first.id : null;
      _selectedCategoryId = null;
      _view = AppView.home;
    }
    await _persistSnapshot();
    _saveSession();
    await _logChange(
      entityType: 'section',
      entityId: sectionId,
      action: 'delete',
      before: before,
      after: null,
    );
    notifyListeners();
  }

  Future<void> moveSection(String sectionId, int delta) async {
    final ordered = [..._sections]
      ..sort((a, b) {
        final order = a.order.compareTo(b.order);
        if (order != 0) return order;
        return a.id.compareTo(b.id);
      });
    final index = ordered.indexWhere((s) => s.id == sectionId);
    if (index == -1) return;
    final newIndex = index + delta;
    if (newIndex < 0 || newIndex >= ordered.length) return;
    final moved = ordered.removeAt(index);
    ordered.insert(newIndex, moved);
    final newOrders = <String, int>{
      for (var i = 0; i < ordered.length; i++) ordered[i].id: i,
    };
    final changed = <Section>[];
    _sections = _sections.map((section) {
      final order = newOrders[section.id] ?? section.order;
      if (order == section.order) return section;
      final updated = section.copyWith(order: order);
      changed.add(updated);
      return updated;
    }).toList();
    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    notifyListeners();

    for (final updated in changed) {
      await _logChange(
        entityType: 'section',
        entityId: updated.id,
        action: 'update',
        before: null,
        after: updated.toMap(),
      );
    }
    final svc = FirebaseService.instance;
    final ready = await svc.ensureReady();
    if (!ready) return;
    for (final updated in changed) {
      await svc.updateSection(updated.id, {'order': updated.order});
    }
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
    final ready = await svc.ensureReady();
    if (ready) {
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
          (c) => !existing.contains(c.id) && sectionIds.contains(c.sectionId),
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
    final ready = await svc.ensureReady();
    if (ready) {
      for (final category in toAdd) {
        await svc.addCategory(category);
      }
    }
    return toAdd.length;
  }

  Future<void> moveCategory(String categoryId, int delta) async {
    final targetIndex = _categories.indexWhere((c) => c.id == categoryId);
    if (targetIndex == -1) return;
    final target = _categories[targetIndex];
    final ordered = _categories
        .where((c) => c.sectionId == target.sectionId)
        .toList()
      ..sort((a, b) {
        final order = a.order.compareTo(b.order);
        if (order != 0) return order;
        return a.id.compareTo(b.id);
      });
    final index = ordered.indexWhere((c) => c.id == categoryId);
    if (index == -1) return;
    final newIndex = index + delta;
    if (newIndex < 0 || newIndex >= ordered.length) return;
    final moved = ordered.removeAt(index);
    ordered.insert(newIndex, moved);
    final newOrders = <String, int>{
      for (var i = 0; i < ordered.length; i++) ordered[i].id: i,
    };
    final changed = <Category>[];
    _categories = _categories.map((category) {
      if (category.sectionId != target.sectionId) return category;
      final order = newOrders[category.id] ?? category.order;
      if (order == category.order) return category;
      final updated = category.copyWith(order: order);
      changed.add(updated);
      return updated;
    }).toList();
    _sortData();
    _ensureSelection();
    await _persistSnapshot();
    notifyListeners();

    for (final updated in changed) {
      await _logChange(
        entityType: 'category',
        entityId: updated.id,
        action: 'update',
        before: null,
        after: updated.toMap(),
      );
    }
    final svc = FirebaseService.instance;
    final ready = await svc.ensureReady();
    if (!ready) return;
    for (final updated in changed) {
      await svc.updateCategory(updated.id, {'order': updated.order});
    }
  }

  Future<int> addSampleItems() async {
    await addSampleCategories();
    final existing = _items.map((i) => i.id).toSet();
    final samples = SeedData.items();
    final categoryIds = _categories.map((c) => c.id).toSet();
    final toAdd = samples
        .where(
          (i) => !existing.contains(i.id) && categoryIds.contains(i.categoryId),
        )
        .toList();
    if (toAdd.isEmpty) return 0;
    _items.addAll(toAdd);
    _sortItems();
    await _persistSnapshot();
    _saveSession();
    notifyListeners();
    final svc = FirebaseService.instance;
    final ready = await svc.ensureReady();
    if (ready) {
      for (final item in toAdd) {
        await svc.addItem(item);
      }
    }
    return toAdd.length;
  }

  Future<void> moveMenuItem(int itemId, int delta) async {
    final targetIndex = _items.indexWhere((i) => i.id == itemId);
    if (targetIndex == -1) return;
    final target = _items[targetIndex];
    final ordered = _items
        .where((item) => item.categoryId == target.categoryId)
        .toList()
      ..sort((a, b) {
        final order = a.order.compareTo(b.order);
        if (order != 0) return order;
        return a.id.compareTo(b.id);
      });
    final index = ordered.indexWhere((i) => i.id == itemId);
    if (index == -1) return;
    final newIndex = index + delta;
    if (newIndex < 0 || newIndex >= ordered.length) return;
    final moved = ordered.removeAt(index);
    ordered.insert(newIndex, moved);
    final newOrders = <int, int>{
      for (var i = 0; i < ordered.length; i++) ordered[i].id: i,
    };
    final changed = <MenuItem>[];
    _items = _items.map((item) {
      if (item.categoryId != target.categoryId) return item;
      final order = newOrders[item.id] ?? item.order;
      if (order == item.order) return item;
      final updated = item.copyWith(order: order);
      changed.add(updated);
      return updated;
    }).toList();
    _sortItems();
    await _persistSnapshot();
    notifyListeners();

    for (final updated in changed) {
      await _logChange(
        entityType: 'menuItem',
        entityId: updated.id.toString(),
        action: 'update',
        before: null,
        after: updated.toMap(),
      );
    }
    final svc = FirebaseService.instance;
    final ready = await svc.ensureReady();
    if (!ready) return;
    for (final updated in changed) {
      await svc.updateItem(updated.id, {'order': updated.order});
    }
  }

  Future<void> addRole(Role role) async {
    _roles.add(role);
    _sortData();
    await _persistSnapshot();
    await _logChange(
      entityType: 'role',
      entityId: role.id,
      action: 'create',
      before: null,
      after: role.toMap(),
    );
    notifyListeners();
  }

  Future<void> updateRole(Role role) async {
    final index = _roles.indexWhere((r) => r.id == role.id);
    if (index != -1) {
      final before = _roles[index].toMap();
      _roles[index] = role;
      _sortData();
      await _persistSnapshot();
      await _logChange(
        entityType: 'role',
        entityId: role.id,
        action: 'update',
        before: before,
        after: role.toMap(),
      );
      notifyListeners();
    }
  }

  Future<void> removeRole(String roleId) async {
    final existing = _roles.where((r) => r.id == roleId).toList();
    if (existing.isEmpty) return;
    final before = existing.first.toMap();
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
    await _logChange(
      entityType: 'role',
      entityId: roleId,
      action: 'delete',
      before: before,
      after: null,
    );
    notifyListeners();
  }

  Future<void> moveRole(String roleId, int delta) async {
    final ordered = [..._roles]
      ..sort((a, b) {
        final order = a.order.compareTo(b.order);
        if (order != 0) return order;
        return a.id.compareTo(b.id);
      });
    final index = ordered.indexWhere((r) => r.id == roleId);
    if (index == -1) return;
    final newIndex = index + delta;
    if (newIndex < 0 || newIndex >= ordered.length) return;
    final moved = ordered.removeAt(index);
    ordered.insert(newIndex, moved);
    final newOrders = <String, int>{
      for (var i = 0; i < ordered.length; i++) ordered[i].id: i,
    };
    final changed = <Role>[];
    _roles = _roles.map((role) {
      final order = newOrders[role.id] ?? role.order;
      if (order == role.order) return role;
      final updated = role.copyWith(order: order);
      changed.add(updated);
      return updated;
    }).toList();
    _sortData();
    await _persistSnapshot();
    notifyListeners();

    for (final updated in changed) {
      await _logChange(
        entityType: 'role',
        entityId: updated.id,
        action: 'update',
        before: null,
        after: updated.toMap(),
      );
    }
    final svc = FirebaseService.instance;
    final ready = await svc.ensureReady();
    if (!ready) return;
    for (final updated in changed) {
      await svc.updateRole(updated.id, {'order': updated.order});
    }
  }

  Future<void> addProfile(Profile profile) async {
    _profiles.add(profile);
    _sortData();
    await _persistSnapshot();
    await _logChange(
      entityType: 'profile',
      entityId: profile.id,
      action: 'create',
      before: null,
      after: profile.toMap(),
    );
    notifyListeners();
  }

  Future<void> updateProfile(Profile profile) async {
    final index = _profiles.indexWhere((p) => p.id == profile.id);
    if (index != -1) {
      final before = _profiles[index].toMap();
      _profiles[index] = profile;
      _sortData();
      await _persistSnapshot();
      await _logChange(
        entityType: 'profile',
        entityId: profile.id,
        action: 'update',
        before: before,
        after: profile.toMap(),
      );
      notifyListeners();
    }
  }

  Future<void> removeProfile(String profileId) async {
    final existing = _profiles.where((p) => p.id == profileId).toList();
    if (existing.isEmpty) return;
    final before = existing.first.toMap();
    _profiles.removeWhere((p) => p.id == profileId);
    await _persistSnapshot();
    await _logChange(
      entityType: 'profile',
      entityId: profileId,
      action: 'delete',
      before: before,
      after: null,
    );
    notifyListeners();
  }

  Future<void> moveProfile(String profileId, int delta) async {
    final ordered = [..._profiles]
      ..sort((a, b) {
        final order = a.order.compareTo(b.order);
        if (order != 0) return order;
        return a.id.compareTo(b.id);
      });
    final index = ordered.indexWhere((p) => p.id == profileId);
    if (index == -1) return;
    final newIndex = index + delta;
    if (newIndex < 0 || newIndex >= ordered.length) return;
    final moved = ordered.removeAt(index);
    ordered.insert(newIndex, moved);
    final newOrders = <String, int>{
      for (var i = 0; i < ordered.length; i++) ordered[i].id: i,
    };
    final changed = <Profile>[];
    _profiles = _profiles.map((profile) {
      final order = newOrders[profile.id] ?? profile.order;
      if (order == profile.order) return profile;
      final updated = profile.copyWith(order: order);
      changed.add(updated);
      return updated;
    }).toList();
    _sortData();
    await _persistSnapshot();
    notifyListeners();

    for (final updated in changed) {
      await _logChange(
        entityType: 'profile',
        entityId: updated.id,
        action: 'update',
        before: null,
        after: updated.toMap(),
      );
    }
    final svc = FirebaseService.instance;
    final ready = await svc.ensureReady();
    if (!ready) return;
    for (final updated in changed) {
      await svc.updateProfile(updated.id, {'order': updated.order});
    }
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
    final before = _orders[index].toMap();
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
    unawaited(
      _logChange(
        entityType: 'order',
        entityId: order.id,
        action: 'update',
        before: before,
        after: _orders[index].toMap(),
      ),
    );
  }

  Future<void> updateRestaurantInfo(RestaurantInfo info) async {
    final before = _restaurantInfo.toMap();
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
    await _persistSnapshot();
    unawaited(
      _logChange(
        entityType: 'restaurantInfo',
        entityId: 'main',
        action: 'update',
        before: before,
        after: info.toMap(),
      ),
    );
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

  // Admin methods
  void goAdminLogin() {
    _view = AppView.adminLogin;
    notifyListeners();
  }

  // Login removed as per user request. Always admin.

  void setAdminView(AdminView view) {
    // Gate admin views based on permissions.
    if (!_isAdmin) return;
    if (!_canAccessView(view)) return;
    _adminView = view;
    notifyListeners();
  }

  void setAdminItemsCategory(String? categoryId) {
    _adminItemsCategoryId = categoryId;
    notifyListeners();
  }

  void openAdminCategoryItems(String categoryId) {
    _adminItemsCategoryId = categoryId;
    if (_adminView == AdminView.items) {
      notifyListeners();
      return;
    }
    setAdminView(AdminView.items);
  }

  bool _canAccessView(AdminView view) {
    // If no profile or no role config, allow everything as fallback.
    final profile = _currentAdminProfile;
    if (profile == null) return true;
    final cfg = _roleConfigs[profile.role];
    if (cfg == null) return true;
    final perms = cfg.permissions;
    switch (view) {
      case AdminView.home:
        return true;
      case AdminView.sections:
      case AdminView.categories:
      case AdminView.items:
      case AdminView.upload:
        return perms.manageMenu;
      case AdminView.media:
        return perms.manageMedia;
      case AdminView.profiles:
        return perms.manageProfiles || perms.manageRoles;
      case AdminView.orders:
        return perms.manageOrders;
      case AdminView.settings:
        return perms.manageSettings;
    }
  }

  @override
  void dispose() {
    for (final sub in _liveSubscriptions) {
      unawaited(sub.cancel());
    }
    super.dispose();
  }

  Future<void> _logChange({
    required String entityType,
    required String entityId,
    required String action,
    Map<String, dynamic>? before,
    Map<String, dynamic>? after,
  }) async {
    final entry = ChangeLogEntry(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      entityType: entityType,
      entityId: entityId,
      action: action,
      before: before,
      after: after,
      userId: _currentAdminProfile?.id,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    _changeLogs.insert(0, entry);
    if (_changeLogs.length > 200) {
      _changeLogs.removeRange(200, _changeLogs.length);
    }
    notifyListeners();
    final svc = FirebaseService.instance;
    if (svc.isReady) {
      try {
        await svc.addChangeLog(entry);
      } catch (_) {
        // ignore logging failures
      }
    }
  }
}
