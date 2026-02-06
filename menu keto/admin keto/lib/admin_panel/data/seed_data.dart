import '../models/models.dart';

// Sections (main, sweets)
const _sectionsData = [
  {
    "id": "main",
    "image": "",
    "order": 0,
    "translations": {"ku": "سەرەکی", "ar": "رئيسي", "fa": "اصلی", "en": "Main"}
  },
  {
    "id": "sweets",
    "image": "",
    "order": 1,
    "translations": {"ku": "شیرینی", "ar": "حلويات", "fa": "شیرینی", "en": "Sweets"}
  },
];

// Categories within each section
const _categoriesData = [
  {
    "id": "drinks",
    "sectionId": "sweets",
    "order": 0,
    "image": "",
    "translations": {
      "ku": "خواردنەوەکان",
      "ar": "مشروبات",
      "fa": "نوشیدنی‌ها",
      "en": "Drinks"
    }
  },
  {
    "id": "sweets",
    "sectionId": "sweets",
    "order": 1,
    "image": "",
    "translations": {
      "ku": "شیرینیەکانی کیتۆ",
      "ar": "حلويات كيتو",
      "fa": "شیرینی کیتو",
      "en": "Keto Sweets"
    }
  },
  {
    "id": "ice_cream",
    "sectionId": "sweets",
    "order": 2,
    "image": "",
    "translations": {
      "ku": "ئایسکرێمی کیتۆ",
      "ar": "آيس كريم كيتو",
      "fa": "بستنی کیتو",
      "en": "Keto Ice Cream"
    }
  },
  {
    "id": "soup",
    "sectionId": "main",
    "order": 0,
    "image": "",
    "translations": {"ku": "شۆربا", "ar": "شوربة", "fa": "سوپ", "en": "Soup"}
  },
  {
    "id": "salads",
    "sectionId": "main",
    "order": 1,
    "image": "",
    "translations": {"ku": "زەڵاتەکان", "ar": "سلطات", "fa": "سالاد", "en": "Salads"}
  },
  {
    "id": "appetizers",
    "sectionId": "main",
    "order": 2,
    "image": "",
    "translations": {"ku": "پێش خواردن", "ar": "مقبلات", "fa": "پیش غذا", "en": "Appetizers"}
  },
  {
    "id": "grilled",
    "sectionId": "main",
    "order": 3,
    "image": "",
    "translations": {"ku": "برژاوەکان", "ar": "مشويات", "fa": "کبابی", "en": "Grilled"}
  },
  {
    "id": "main_dishes",
    "sectionId": "main",
    "order": 4,
    "image": "",
    "translations": {"ku": "ژەمە سەرەکیەکان", "ar": "الوجبات الرئيسية", "fa": "غذاهای اصلی", "en": "Main Dishes"}
  },
  {
    "id": "burger",
    "sectionId": "main",
    "order": 5,
    "image": "",
    "translations": {"ku": "بەرگری کیتۆ", "ar": "برغر كيتو", "fa": "برگر کیتو", "en": "Keto Burger"}
  },
  {
    "id": "pizza",
    "sectionId": "main",
    "order": 6,
    "image": "",
    "translations": {"ku": "پیتزای بادەم", "ar": "بيتزا اللوز", "fa": "پیتزا بادام", "en": "Almond Pizza"}
  },
  {
    "id": "market",
    "sectionId": "main",
    "order": 7,
    "image": "",
    "translations": {"ku": "ماڕکێت", "ar": "ماركت", "fa": "مارکت", "en": "Market"}
  },
];

// Menu items (add via admin when ready).
const _itemsData = [];

// Roles for the team section (add via admin when ready).
const _rolesData = [];

// Sample team profiles (add via admin when ready).
const _profilesData = [];


class SeedData {
  static List<Section> sections() =>
      _sectionsData.map((e) => Section.fromMap(e)).toList()..sort((a, b) => a.order.compareTo(b.order));

  static List<Category> categories() =>
      _categoriesData.map((e) => Category.fromMap(e)).toList()..sort((a, b) => a.order.compareTo(b.order));

  static List<MenuItem> items() {
    final items = _itemsData.map((e) => MenuItem.fromMap(e)).toList();
    for (var i = 0; i < items.length; i++) {
      items[i] = items[i].copyWith(order: i);
    }
    return items;
  }

  static List<Role> roles() =>
      _rolesData.map((e) => Role.fromMap(e)).toList()..sort((a, b) => a.order.compareTo(b.order));

  static List<Profile> profiles() =>
      _profilesData.map((e) => Profile.fromMap(e)).toList()..sort((a, b) => a.order.compareTo(b.order));
}
