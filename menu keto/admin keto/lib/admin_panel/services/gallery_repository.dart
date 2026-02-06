import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/gallery_image.dart';

class GalleryRepository {
  GalleryRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('gallery_images');

  Query<Map<String, dynamic>> _baseQuery() {
    return _col.orderBy('createdAt', descending: true);
  }

  Stream<List<GalleryImage>> watchAll() {
    return _baseQuery().snapshots().map(
          (snap) => snap.docs
              .map((doc) => GalleryImage.fromMap(doc.data(), id: doc.id))
              .toList(),
        );
  }

  Future<List<GalleryImage>> fetchAll() async {
    final snap = await _baseQuery().get();
    return snap.docs
        .map((doc) => GalleryImage.fromMap(doc.data(), id: doc.id))
        .toList();
  }

  Future<List<GalleryImage>> fetchPage({
    int limit = 60,
    int? startAfterCreatedAt,
  }) async {
    var query = _baseQuery().limit(limit);
    if (startAfterCreatedAt != null) {
      query = query.startAfter([startAfterCreatedAt]);
    }
    final snap = await query.get();
    return snap.docs
        .map((doc) => GalleryImage.fromMap(doc.data(), id: doc.id))
        .toList();
  }

  Future<GalleryImage?> findByDataUri(String dataUri) async {
    final trimmed = dataUri.trim();
    if (trimmed.isEmpty) return null;
    final snap =
        await _col.where('dataUri', isEqualTo: trimmed).limit(1).get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    return GalleryImage.fromMap(doc.data(), id: doc.id);
  }

  Future<GalleryImage> create(GalleryImage image) async {
    final existing = await findByDataUri(image.dataUri);
    if (existing != null && existing.id.isNotEmpty) {
      return existing.copyWith(isSynced: true);
    }
    final data = image.toMap(includeId: false);
    final doc = await _col.add(data);
    return image.copyWith(id: doc.id, isSynced: true);
  }

  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }

  Future<void> update(String id, Map<String, dynamic> data) async {
    await _col.doc(id).set(data, SetOptions(merge: true));
  }
}
