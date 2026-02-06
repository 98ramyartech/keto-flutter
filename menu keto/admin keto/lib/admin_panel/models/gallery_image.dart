class GalleryImage {
  final String id;
  final String dataUri;
  final String category;
  final int createdAt;
  final int width;
  final int height;
  final int byteSize;
  final bool isSynced;

  const GalleryImage({
    required this.id,
    required this.dataUri,
    required this.createdAt,
    required this.width,
    required this.height,
    required this.byteSize,
    this.category = '',
    this.isSynced = true,
  });

  factory GalleryImage.local({
    required String dataUri,
    required int width,
    required int height,
    required int byteSize,
    String category = '',
  }) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    return GalleryImage(
      id: 'local_$ts',
      dataUri: dataUri,
      createdAt: ts,
      width: width,
      height: height,
      byteSize: byteSize,
      category: category,
      isSynced: false,
    );
  }

  factory GalleryImage.fromMap(Map<String, dynamic> map, {String? id}) {
    return GalleryImage(
      id: id ?? map['id']?.toString() ?? '',
      dataUri: map['dataUri'] as String? ?? '',
      category: map['category'] as String? ?? '',
      createdAt: (map['createdAt'] as num?)?.toInt() ?? 0,
      width: (map['width'] as num?)?.toInt() ?? 0,
      height: (map['height'] as num?)?.toInt() ?? 0,
      byteSize: (map['byteSize'] as num?)?.toInt() ?? 0,
      isSynced: map['isSynced'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) => {
    if (includeId) 'id': id,
    'dataUri': dataUri,
    'category': category,
    'createdAt': createdAt,
    'width': width,
    'height': height,
    'byteSize': byteSize,
    'isSynced': isSynced,
  };

  GalleryImage copyWith({
    String? id,
    String? dataUri,
    String? category,
    int? createdAt,
    int? width,
    int? height,
    int? byteSize,
    bool? isSynced,
  }) {
    return GalleryImage(
      id: id ?? this.id,
      dataUri: dataUri ?? this.dataUri,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      width: width ?? this.width,
      height: height ?? this.height,
      byteSize: byteSize ?? this.byteSize,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
