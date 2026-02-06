import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../firebase_options.dart';
import '../models/models.dart';
import '../models/admin_models.dart';

class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  bool _initialized = false;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  bool get isReady => _initialized;

  Future<void> init() async {
    if (_initialized) return;
    if (Firebase.apps.isEmpty) {
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      } catch (_) {
        await Firebase.initializeApp();
      }
    }
    await _ensureAuth();
    _initialized = true;
  }

  Future<bool> ensureReady() async {
    if (_initialized) return true;
    try {
      await init();
    } catch (_) {
      return false;
    }
    return _initialized;
  }

  Future<void> _ensureAuth() async {
    final auth = FirebaseAuth.instance;
    if (auth.currentUser != null) return;
    try {
      await auth.signInAnonymously();
    } catch (_) {
      // Allow offline startup; Firestore will sync when auth is available.
    }
    if (kDebugMode && auth.currentUser != null) {
      debugPrint('Admin Auth UID: ${auth.currentUser!.uid}');
    }
  }

  Future<List<MenuItem>> fetchItems({bool serverOnly = false}) async {
    final options =
        serverOnly ? const GetOptions(source: Source.server) : null;
    final snap = await _db.collection('menuItems').get(options);
    return snap.docs.map((d) => MenuItem.fromMap(d.data())).toList();
  }

  Future<List<Category>> fetchCategories({bool serverOnly = false}) async {
    final options =
        serverOnly ? const GetOptions(source: Source.server) : null;
    final snap = await _db.collection('categories').get(options);
    return snap.docs.map((d) => Category.fromMap(d.data())).toList();
  }

  Future<List<Section>> fetchSections({bool serverOnly = false}) async {
    final options =
        serverOnly ? const GetOptions(source: Source.server) : null;
    final snap = await _db.collection('sections').get(options);
    return snap.docs.map((d) => Section.fromMap(d.data())).toList();
  }

  Future<List<Role>> fetchRoles({bool serverOnly = false}) async {
    final options =
        serverOnly ? const GetOptions(source: Source.server) : null;
    final snap = await _db.collection('roles').get(options);
    return snap.docs.map((d) => Role.fromMap(d.data())).toList();
  }

  Future<List<Profile>> fetchProfiles({bool serverOnly = false}) async {
    final options =
        serverOnly ? const GetOptions(source: Source.server) : null;
    final snap = await _db.collection('profiles').get(options);
    return snap.docs.map((d) => Profile.fromMap(d.data())).toList();
  }

  Future<RestaurantInfo?> fetchRestaurantInfo() async {
    if (!_initialized) return null;
    final doc = await _db.collection('restaurantInfo').doc('main').get();
    final data = doc.data();
    if (data == null) return null;
    return RestaurantInfo.fromMap(data);
  }

  Stream<List<MenuItem>> watchItems() {
    return _db.collection('menuItems').snapshots().map(
          (snap) => snap.docs.map((d) => MenuItem.fromMap(d.data())).toList(),
        );
  }

  Stream<List<Category>> watchCategories() {
    return _db.collection('categories').snapshots().map(
          (snap) => snap.docs.map((d) => Category.fromMap(d.data())).toList(),
        );
  }

  Stream<List<Section>> watchSections() {
    return _db.collection('sections').snapshots().map(
          (snap) => snap.docs.map((d) => Section.fromMap(d.data())).toList(),
        );
  }

  Stream<List<Role>> watchRoles() {
    return _db.collection('roles').snapshots().map(
          (snap) => snap.docs.map((d) => Role.fromMap(d.data())).toList(),
        );
  }

  Stream<List<Profile>> watchProfiles() {
    return _db.collection('profiles').snapshots().map(
          (snap) => snap.docs.map((d) => Profile.fromMap(d.data())).toList(),
        );
  }

  Stream<RestaurantInfo?> watchRestaurantInfo() {
    return _db.collection('restaurantInfo').doc('main').snapshots().map(
      (snap) {
        final data = snap.data();
        if (data == null) return null;
        return RestaurantInfo.fromMap(data);
      },
    );
  }

  Future<String?> placeOrder(Order order) async {
    if (!_initialized) return null;
    final doc = await _db.collection('orders').add(order.toFirestoreMap());
    return doc.id;
  }

  Stream<List<Order>> watchOrders() {
    return _db
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => Order.fromMap(d.data(), id: d.id)).toList(),
        );
  }

  Future<List<Order>> fetchOrders() async {
    if (!_initialized) return [];
    final snap = await _db
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map((d) => Order.fromMap(d.data(), id: d.id)).toList();
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    if (!_initialized) return;
    await _db.collection('orders').doc(orderId).update({'status': status});
  }

  Future<void> upsertRestaurantInfo(RestaurantInfo info) async {
    if (!_initialized) return;
    await _db.collection('restaurantInfo').doc('main').set(info.toMap());
  }

  // Admin methods
  Future<void> addItem(MenuItem item) async {
    if (!_initialized) return;
    await _db.collection('menuItems').add({
      'id': item.id,
      'categoryId': item.categoryId,
      'price': item.price,
      'image': item.image,
      'emoji': item.emoji,
      'order': item.order,
      'translations': {
        'ku': {
          'name': item.translations[Language.ku]?.name ?? '',
          'description': item.translations[Language.ku]?.description,
          'ingredients': item.translations[Language.ku]?.ingredients,
        },
        'ar': {
          'name': item.translations[Language.ar]?.name ?? '',
          'description': item.translations[Language.ar]?.description,
          'ingredients': item.translations[Language.ar]?.ingredients,
        },
        'fa': {
          'name': item.translations[Language.fa]?.name ?? '',
          'description': item.translations[Language.fa]?.description,
          'ingredients': item.translations[Language.fa]?.ingredients,
        },
        'en': {
          'name': item.translations[Language.en]?.name ?? '',
          'description': item.translations[Language.en]?.description,
          'ingredients': item.translations[Language.en]?.ingredients,
        },
      },
    });
  }

  Future<void> updateItem(int itemId, Map<String, dynamic> data) async {
    if (!_initialized) return;
    final snap = await _db
        .collection('menuItems')
        .where('id', isEqualTo: itemId)
        .get();
    if (snap.docs.isNotEmpty) {
      await snap.docs.first.reference.update(data);
    }
  }

  Future<void> deleteItem(int itemId) async {
    if (!_initialized) return;
    final snap = await _db
        .collection('menuItems')
        .where('id', isEqualTo: itemId)
        .get();
    for (var doc in snap.docs) {
      await doc.reference.delete();
    }
  }

  Future<void> addCategory(Category category) async {
    if (!_initialized) return;
    await _db.collection('categories').add({
      'id': category.id,
      'sectionId': category.sectionId,
      'image': category.image,
      'order': category.order,
      'isActive': category.isActive,
      'translations': {
        'ku': category.translations[Language.ku] ?? '',
        'ar': category.translations[Language.ar] ?? '',
        'fa': category.translations[Language.fa] ?? '',
        'en': category.translations[Language.en] ?? '',
      },
    });
  }

  Future<void> updateCategory(
    String categoryId,
    Map<String, dynamic> data,
  ) async {
    if (!_initialized) return;
    final snap = await _db
        .collection('categories')
        .where('id', isEqualTo: categoryId)
        .get();
    if (snap.docs.isNotEmpty) {
      await snap.docs.first.reference.update(data);
    }
  }

  Future<void> deleteCategory(String categoryId) async {
    if (!_initialized) return;
    final snap = await _db
        .collection('categories')
        .where('id', isEqualTo: categoryId)
        .get();
    for (var doc in snap.docs) {
      await doc.reference.delete();
    }
  }

  Future<void> addSection(Section section) async {
    if (!_initialized) return;
    await _db.collection('sections').add({
      'id': section.id,
      'image': section.image,
      'order': section.order,
      'translations': {
        'ku': section.translations[Language.ku] ?? '',
        'ar': section.translations[Language.ar] ?? '',
        'fa': section.translations[Language.fa] ?? '',
        'en': section.translations[Language.en] ?? '',
      },
    });
  }

  Future<void> updateSection(
    String sectionId,
    Map<String, dynamic> data,
  ) async {
    if (!_initialized) return;
    final snap = await _db
        .collection('sections')
        .where('id', isEqualTo: sectionId)
        .get();
    if (snap.docs.isNotEmpty) {
      await snap.docs.first.reference.update(data);
    }
  }

  Future<void> deleteSection(String sectionId) async {
    if (!_initialized) return;
    final snap = await _db
        .collection('sections')
        .where('id', isEqualTo: sectionId)
        .get();
    for (var doc in snap.docs) {
      await doc.reference.delete();
    }
  }

  Future<void> addRole(Role role) async {
    if (!_initialized) return;
    await _db.collection('roles').add(role.toMap());
  }

  Future<void> updateRole(String roleId, Map<String, dynamic> data) async {
    if (!_initialized) return;
    final snap = await _db
        .collection('roles')
        .where('id', isEqualTo: roleId)
        .get();
    if (snap.docs.isNotEmpty) {
      await snap.docs.first.reference.update(data);
    }
  }

  Future<void> deleteRole(String roleId) async {
    if (!_initialized) return;
    final snap = await _db
        .collection('roles')
        .where('id', isEqualTo: roleId)
        .get();
    for (var doc in snap.docs) {
      await doc.reference.delete();
    }
  }

  Future<void> addProfile(Profile profile) async {
    if (!_initialized) return;
    await _db.collection('profiles').add(profile.toMap());
  }

  Future<void> updateProfile(
    String profileId,
    Map<String, dynamic> data,
  ) async {
    if (!_initialized) return;
    final snap = await _db
        .collection('profiles')
        .where('id', isEqualTo: profileId)
        .get();
    if (snap.docs.isNotEmpty) {
      await snap.docs.first.reference.update(data);
    }
  }

  Future<void> deleteProfile(String profileId) async {
    if (!_initialized) return;
    final snap = await _db
        .collection('profiles')
        .where('id', isEqualTo: profileId)
        .get();
    for (var doc in snap.docs) {
      await doc.reference.delete();
    }
  }

  // Admin config & role permissions
  Future<AdminConfig?> fetchAdminConfig() async {
    if (!_initialized) return null;
    final doc = await _db.collection('adminConfig').doc('main').get();
    final data = doc.data();
    if (data == null) return null;
    return AdminConfig.fromMap(data);
  }

  Future<void> saveAdminConfig(AdminConfig config) async {
    if (!_initialized) return;
    await _db.collection('adminConfig').doc('main').set(config.toMap(), SetOptions(merge: true));
  }

  Future<List<AdminRoleConfig>> fetchAdminRoleConfigs() async {
    if (!_initialized) return [];
    final snap = await _db.collection('adminRoleConfigs').get();
    return snap.docs
        .map((d) => AdminRoleConfig.fromMap(d.data()))
        .toList();
  }

  Stream<AdminConfig?> watchAdminConfig() {
    return _db.collection('adminConfig').doc('main').snapshots().map((doc) {
      final data = doc.data();
      if (data == null) return null;
      return AdminConfig.fromMap(data);
    });
  }

  Stream<List<AdminRoleConfig>> watchAdminRoleConfigs() {
    return _db.collection('adminRoleConfigs').snapshots().map(
          (snap) =>
              snap.docs.map((d) => AdminRoleConfig.fromMap(d.data())).toList(),
        );
  }

  Future<void> saveAdminRoleConfig(AdminRoleConfig config) async {
    if (!_initialized) return;
    await _db
        .collection('adminRoleConfigs')
        .doc(config.roleId)
        .set(config.toMap(), SetOptions(merge: true));
  }

  // Audit log
  Future<void> addChangeLog(ChangeLogEntry entry) async {
    if (!_initialized) return;
    await _db.collection('changeLogs').add(entry.toMap());
  }

  Future<List<ChangeLogEntry>> fetchChangeLogs({int limit = 100}) async {
    if (!_initialized) return [];
    final snap = await _db
        .collection('changeLogs')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs
        .map(
          (d) => ChangeLogEntry.fromMap(d.data()),
        )
        .toList();
  }

  Stream<List<ChangeLogEntry>> watchChangeLogs({int limit = 100}) {
    return _db
        .collection('changeLogs')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ChangeLogEntry.fromMap(d.data()))
              .toList(),
        );
  }

  Future<void> replaceImageReferences(String oldUrl, String newUrl) async {
    if (!_initialized) return;
    if (oldUrl.trim().isEmpty) return;
    await _replaceImageInCollection('menuItems', oldUrl, newUrl);
    await _replaceImageInCollection('categories', oldUrl, newUrl);
    await _replaceImageInCollection('sections', oldUrl, newUrl);
    await _replaceImageInCollection('profiles', oldUrl, newUrl);
  }

  Future<void> _replaceImageInCollection(
    String collection,
    String oldUrl,
    String newUrl,
  ) async {
    final snap =
        await _db.collection(collection).where('image', isEqualTo: oldUrl).get();
    for (final doc in snap.docs) {
      await doc.reference.update({'image': newUrl});
    }
  }

  // Images are stored directly in Firestore documents as data URIs.
}
