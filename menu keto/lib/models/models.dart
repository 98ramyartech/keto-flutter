import 'package:flutter/widgets.dart';

enum Language { ku, ar, fa, en }

Language languageFromCode(String code) {
  switch (code.toLowerCase()) {
    case 'ku':
      return Language.ku;
    case 'ar':
      return Language.ar;
    case 'fa':
      return Language.fa;
    default:
      return Language.en;
  }
}

extension LanguageX on Language {
  String get code => toString().split('.').last;
  bool get isRtl => this != Language.en;
  TextDirection get direction => isRtl ? TextDirection.rtl : TextDirection.ltr;
  Locale get locale => Locale(code);
}

class ItemTranslation {
  final String name;
  final String? description;
  final String? ingredients;

  const ItemTranslation({
    required this.name,
    this.description,
    this.ingredients,
  });

  factory ItemTranslation.fromMap(Map<String, dynamic> map) {
    return ItemTranslation(
      name: map['name'] as String? ?? '',
      description: map['description'] as String?,
      ingredients: map['ingredients'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    final data = <String, dynamic>{'name': name};
    if (description != null) data['description'] = description;
    if (ingredients != null) data['ingredients'] = ingredients;
    return data;
  }
}

class MenuItem {
  final int id;
  final String categoryId;
  final double price;
  final String image;
  final String? emoji;
  final Map<Language, ItemTranslation> translations;
  final int order;

  const MenuItem({
    required this.id,
    required this.categoryId,
    required this.price,
    required this.image,
    required this.translations,
    this.emoji,
    this.order = 0,
  });

  factory MenuItem.fromMap(Map<String, dynamic> map) {
    return MenuItem(
      id: (map['id'] as num).toInt(),
      categoryId: map['categoryId'] as String,
      price: (map['price'] as num).toDouble(),
      image: map['image'] as String? ?? '',
      emoji: map['emoji'] as String?,
      order: (map['order'] as num?)?.toInt() ?? 0,
      translations: (map['translations'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(
          languageFromCode(key),
          ItemTranslation.fromMap(value as Map<String, dynamic>),
        ),
      ),
    );
  }

  String name(Language lang) =>
      translations[lang]?.name ?? translations[Language.en]?.name ?? '';

  Map<String, dynamic> toMap() => {
    'id': id,
    'categoryId': categoryId,
    'price': price,
    'image': image,
    if (emoji != null) 'emoji': emoji,
    'order': order,
    'translations': translations.map(
      (key, value) => MapEntry(key.code, value.toMap()),
    ),
  };
}

class Section {
  final String id;
  final String image;
  final Map<Language, String> translations;
  final int order;

  const Section({
    required this.id,
    required this.image,
    required this.translations,
    this.order = 0,
  });

  factory Section.fromMap(Map<String, dynamic> map) {
    return Section(
      id: map['id'] as String,
      image: map['image'] as String? ?? '',
      order: (map['order'] as num?)?.toInt() ?? 0,
      translations: (map['translations'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(languageFromCode(key), value as String),
      ),
    );
  }

  String label(Language lang) =>
      translations[lang] ?? translations[Language.en] ?? id;

  Map<String, dynamic> toMap() => {
    'id': id,
    'image': image,
    'order': order,
    'translations': translations.map((key, value) => MapEntry(key.code, value)),
  };
}

class Category {
  final String id;
  final String sectionId;
  final String image;
  final Map<Language, String> translations;
  final int order;
  final bool isActive;

  const Category({
    required this.id,
    required this.sectionId,
    required this.image,
    required this.translations,
    this.order = 0,
    this.isActive = true,
  });

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      sectionId: map['sectionId'] as String,
      image: map['image'] as String? ?? '',
      order: (map['order'] as num?)?.toInt() ?? 0,
      isActive: map['isActive'] as bool? ?? true,
      translations: (map['translations'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(languageFromCode(key), value as String),
      ),
    );
  }

  String label(Language lang) =>
      translations[lang] ?? translations[Language.en] ?? id;

  Map<String, dynamic> toMap() => {
    'id': id,
    'sectionId': sectionId,
    'image': image,
    'order': order,
    'isActive': isActive,
    'translations': translations.map((key, value) => MapEntry(key.code, value)),
  };
}

class Role {
  final String id;
  final String name;
  final Map<Language, String> translations;
  final int order;

  const Role({
    required this.id,
    required this.name,
    required this.translations,
    this.order = 0,
  });

  factory Role.fromMap(Map<String, dynamic> map) {
    return Role(
      id: map['id'] as String,
      name: map['name'] as String? ?? '',
      order: (map['order'] as num?)?.toInt() ?? 0,
      translations: (map['translations'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(languageFromCode(key), value as String),
      ),
    );
  }

  String label(Language lang) =>
      translations[lang] ?? translations[Language.en] ?? name;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'order': order,
    'translations': translations.map((key, value) => MapEntry(key.code, value)),
  };

  Role copyWith({
    String? id,
    String? name,
    Map<Language, String>? translations,
    int? order,
  }) {
    return Role(
      id: id ?? this.id,
      name: name ?? this.name,
      translations: translations ?? this.translations,
      order: order ?? this.order,
    );
  }
}

class Profile {
  final String id;
  final String role;
  final String name;
  final Map<Language, String> translations;
  final Map<Language, String?> descriptions;
  final String image;
  final String? phone;
  final String? email;
  final Map<String, String> socials;
  final bool isActive;
  final int order;

  const Profile({
    required this.id,
    required this.role,
    required this.name,
    required this.translations,
    required this.descriptions,
    required this.socials,
    this.image = '',
    this.phone,
    this.email,
    this.isActive = true,
    this.order = 0,
  });

  factory Profile.fromMap(Map<String, dynamic> map) {
    final translations = (map['translations'] as Map<String, dynamic>).map(
      (key, value) => MapEntry(languageFromCode(key), value['name'] as String),
    );
    final desc = (map['translations'] as Map<String, dynamic>).map(
      (key, value) =>
          MapEntry(languageFromCode(key), value['description'] as String?),
    );

    return Profile(
      id: map['id'] as String,
      role: map['role'] as String,
      name: map['name'] as String? ?? '',
      image: map['image'] as String? ?? '',
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      socials: Map<String, String>.from(map['socials'] as Map? ?? {}),
      isActive: map['isActive'] as bool? ?? true,
      order: (map['order'] as num?)?.toInt() ?? 0,
      translations: translations,
      descriptions: desc,
    );
  }

  String displayName(Language lang) =>
      translations[lang] ?? translations[Language.en] ?? name;
  String? bio(Language lang) => descriptions[lang] ?? descriptions[Language.en];

  Map<String, dynamic> toMap() {
    final languageKeys = <Language>{...translations.keys, ...descriptions.keys};
    final translationMap = <String, dynamic>{};
    for (final lang in languageKeys) {
      translationMap[lang.code] = {
        'name': translations[lang] ?? name,
        'description': descriptions[lang],
      };
    }
    return {
      'id': id,
      'role': role,
      'name': name,
      'image': image,
      'phone': phone,
      'email': email,
      'socials': socials,
      'isActive': isActive,
      'order': order,
      'translations': translationMap,
    };
  }

  Profile copyWith({
    String? id,
    String? role,
    String? name,
    Map<Language, String>? translations,
    Map<Language, String?>? descriptions,
    String? image,
    String? phone,
    String? email,
    Map<String, String>? socials,
    bool? isActive,
    int? order,
  }) {
    return Profile(
      id: id ?? this.id,
      role: role ?? this.role,
      name: name ?? this.name,
      translations: translations ?? this.translations,
      descriptions: descriptions ?? this.descriptions,
      image: image ?? this.image,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      socials: socials ?? this.socials,
      isActive: isActive ?? this.isActive,
      order: order ?? this.order,
    );
  }
}

class CartLine {
  final MenuItem item;
  final int quantity;

  const CartLine({required this.item, required this.quantity});

  double get total => item.price * quantity;

  CartLine copyWith({MenuItem? item, int? quantity}) {
    return CartLine(
      item: item ?? this.item,
      quantity: quantity ?? this.quantity,
    );
  }
}

class RestaurantInfo {
  final Map<Language, String> names;
  final Map<Language, String> addresses;
  final Map<Language, String> slogans;
  final String phone;

  const RestaurantInfo({
    required this.names,
    required this.addresses,
    required this.slogans,
    required this.phone,
  });

  factory RestaurantInfo.empty() =>
      const RestaurantInfo(names: {}, addresses: {}, slogans: {}, phone: '');

  String nameFor(Language lang, String fallback) =>
      _value(names, lang, fallback);
  String addressFor(Language lang, String fallback) =>
      _value(addresses, lang, fallback);
  String sloganFor(Language lang, String fallback) =>
      _value(slogans, lang, fallback);

  static String _value(
    Map<Language, String> map,
    Language lang,
    String fallback,
  ) {
    final value = map[lang];
    if (value != null && value.trim().isNotEmpty) return value;
    return fallback;
  }

  factory RestaurantInfo.fromMap(Map<String, dynamic> map) {
    return RestaurantInfo(
      names: _languageMap(map['names']),
      addresses: _languageMap(map['addresses']),
      slogans: _languageMap(map['slogans']),
      phone: map['phone'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'names': _toCodeMap(names),
    'addresses': _toCodeMap(addresses),
    'slogans': _toCodeMap(slogans),
    'phone': phone,
  };

  static Map<Language, String> _languageMap(dynamic value) {
    if (value is! Map) return {};
    final result = <Language, String>{};
    value.forEach((key, val) {
      if (val is String && val.trim().isNotEmpty) {
        result[languageFromCode(key.toString())] = val;
      }
    });
    return result;
  }

  static Map<String, String> _toCodeMap(Map<Language, String> map) {
    return map.map((key, value) => MapEntry(key.code, value));
  }
}

enum PrinterType { network, bluetooth, usb }

class PrinterSettings {
  final PrinterType type;
  final String? deviceName;
  final String? vendorId;
  final String? productId;
  final String? macAddress;
  final String host;
  final int port;
  final int paperSize;

  const PrinterSettings({
    this.type = PrinterType.network,
    this.deviceName,
    this.vendorId,
    this.productId,
    this.macAddress,
    required this.host,
    this.port = 9100,
    this.paperSize = 80,
  });

  bool get isValid {
    if (type == PrinterType.network) return host.trim().isNotEmpty;
    if (type == PrinterType.bluetooth) return macAddress?.isNotEmpty == true;
    if (type == PrinterType.usb) return vendorId != null && productId != null;
    return false;
  }

  factory PrinterSettings.fromMap(Map<String, dynamic> map) {
    return PrinterSettings(
      type: PrinterType.values.firstWhere(
        (e) => e.toString() == (map['type'] ?? 'PrinterType.network'),
        orElse: () => PrinterType.network,
      ),
      deviceName: map['deviceName'] as String?,
      vendorId: map['vendorId']?.toString(),
      productId: map['productId']?.toString(),
      macAddress: map['macAddress'] as String?,
      host: map['host'] as String? ?? '',
      port: (map['port'] as num?)?.toInt() ?? 9100,
      paperSize: (map['paperSize'] as num?)?.toInt() ?? 80,
    );
  }

  Map<String, dynamic> toMap() => {
    'type': type.toString(),
    'deviceName': deviceName,
    'vendorId': vendorId,
    'productId': productId,
    'macAddress': macAddress,
    'host': host,
    'port': port,
    'paperSize': paperSize,
  };
}

class OrderLine {
  final int itemId;
  final int quantity;

  const OrderLine({required this.itemId, required this.quantity});

  factory OrderLine.fromMap(Map<String, dynamic> map) {
    return OrderLine(
      itemId: (map['id'] as num?)?.toInt() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {'id': itemId, 'quantity': quantity};
}

class Order {
  final String id;
  final List<OrderLine> items;
  final double total;
  final int createdAt;
  final String status;
  final bool isLocal;

  const Order({
    required this.id,
    required this.items,
    required this.total,
    required this.createdAt,
    required this.status,
    this.isLocal = false,
  });

  factory Order.fromMap(
    Map<String, dynamic> map, {
    String? id,
    bool isLocal = false,
  }) {
    final rawItems = map['items'];
    final items = <OrderLine>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map) {
          items.add(OrderLine.fromMap(Map<String, dynamic>.from(entry)));
        }
      }
    }
    return Order(
      id: id ?? map['id']?.toString() ?? '',
      items: items,
      total: (map['total'] as num?)?.toDouble() ?? 0,
      createdAt: (map['createdAt'] as num?)?.toInt() ?? 0,
      status: map['status'] as String? ?? 'new',
      isLocal: isLocal,
    );
  }

  Order copyWith({
    String? id,
    List<OrderLine>? items,
    double? total,
    int? createdAt,
    String? status,
    bool? isLocal,
  }) {
    return Order(
      id: id ?? this.id,
      items: items ?? this.items,
      total: total ?? this.total,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      isLocal: isLocal ?? this.isLocal,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'items': items.map((e) => e.toMap()).toList(),
    'total': total,
    'createdAt': createdAt,
    'status': status,
    'isLocal': isLocal,
  };

  Map<String, dynamic> toFirestoreMap() => {
    'items': items.map((e) => e.toMap()).toList(),
    'total': total,
    'createdAt': createdAt,
    'status': status,
  };
}

class AppDataSnapshot {
  final List<Section> sections;
  final List<Category> categories;
  final List<MenuItem> items;
  final List<Role> roles;
  final List<Profile> profiles;
  final RestaurantInfo? restaurantInfo;

  const AppDataSnapshot({
    required this.sections,
    required this.categories,
    required this.items,
    required this.roles,
    required this.profiles,
    this.restaurantInfo,
  });

  factory AppDataSnapshot.fromMap(Map<String, dynamic> map) {
    return AppDataSnapshot(
      sections: _parseList(map['sections'], Section.fromMap),
      categories: _parseList(map['categories'], Category.fromMap),
      items: _parseList(map['items'], MenuItem.fromMap),
      roles: _parseList(map['roles'], Role.fromMap),
      profiles: _parseList(map['profiles'], Profile.fromMap),
      restaurantInfo: map['restaurantInfo'] is Map
          ? RestaurantInfo.fromMap(
              Map<String, dynamic>.from(map['restaurantInfo'] as Map),
            )
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
    'sections': sections.map((e) => e.toMap()).toList(),
    'categories': categories.map((e) => e.toMap()).toList(),
    'items': items.map((e) => e.toMap()).toList(),
    'roles': roles.map((e) => e.toMap()).toList(),
    'profiles': profiles.map((e) => e.toMap()).toList(),
    if (restaurantInfo != null) 'restaurantInfo': restaurantInfo!.toMap(),
  };

  static List<T> _parseList<T>(
    dynamic value,
    T Function(Map<String, dynamic>) fromMap,
  ) {
    if (value is! List) return <T>[];
    final items = <T>[];
    for (final entry in value) {
      if (entry is Map) {
        items.add(fromMap(Map<String, dynamic>.from(entry)));
      }
    }
    return items;
  }
}
