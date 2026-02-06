import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme.dart';
import '../utils/responsive.dart';

class TopHeaderBar extends StatelessWidget {
  final bool isHome;
  final int cartCount;
  final Language lang;
  final ValueChanged<Language> onLanguageChanged;
  final VoidCallback onBack;
  final VoidCallback onOpenCart;
  final double height;

  const TopHeaderBar({
    super.key,
    required this.isHome,
    required this.cartCount,
    required this.lang,
    required this.onLanguageChanged,
    required this.onBack,
    required this.onOpenCart,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final isRtl = lang.isRtl;
    final isCompact = context.isNarrow;
    final edgeH = context.rSize(16);
    final edgeV = context.rSize(12);
    final icon16 = context.rSize(16);
    final icon18 = context.rSize(18);
    final icon20 = context.rSize(20);
    final cartSize = context.rSize(40);
    final badgeSize = context.rSize(20);
    final chipRadius = context.rSize(14);
    final contentMaxWidth = Responsive.contentMaxWidth(context);

    Widget constrained(Widget child) {
      return Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: contentMaxWidth),
          child: child,
        ),
      );
    }

    return SizedBox(
      height: height,
      child: Container(
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: edgeH, vertical: edgeV),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: constrained(
          Row(
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            children: [
              if (!isHome)
                IconButton(
                  onPressed: onBack,
                  icon: Icon(
                    Icons.arrow_back_ios_new,
                    textDirection: isRtl
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                  ),
                  iconSize: icon20,
                  color: KetoTheme.accent,
                )
              else
                SizedBox(width: context.rSize(isCompact ? 28 : 40)),
              // Language Selector (styled like Admin/Cart)
              Expanded(
                child: Align(
                  alignment:
                      isRtl ? Alignment.centerLeft : Alignment.centerRight,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: context.rSize(8),
                    runSpacing: context.rSize(6),
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: KetoTheme.primary,
                          borderRadius: BorderRadius.circular(chipRadius),
                          border: Border.all(
                            color: KetoTheme.accent.withValues(alpha: 0.4),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: PopupMenuButton<Language>(
                          onSelected: (newLang) => onLanguageChanged(newLang),
                          color: const Color(0xFF2B160C),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          itemBuilder: (context) {
                            return Language.values.map((l) {
                              final label = _languageLabel(l, lang);
                              return PopupMenuItem<Language>(
                                value: l,
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              );
                            }).toList();
                          },
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.rSize(12),
                              vertical: context.rSize(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.language,
                                  size: icon16,
                                  color: KetoTheme.accent,
                                ),
                                SizedBox(width: context.rSize(6)),
                                Text(
                                  _languageLabel(lang, lang),
                                  style: TextStyle(
                                    color: KetoTheme.accent,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                                SizedBox(width: context.rSize(6)),
                                Icon(
                                  Icons.arrow_drop_down,
                                  size: icon18,
                                  color: KetoTheme.accent,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Cart Button
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: cartSize,
                            height: cartSize,
                            decoration: BoxDecoration(
                              color: KetoTheme.primary,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: IconButton(
                              onPressed: onOpenCart,
                              icon: Icon(
                                Icons.shopping_bag_outlined,
                                size: icon18,
                                color: KetoTheme.accent,
                              ),
                              padding: EdgeInsets.zero,
                            ),
                          ),
                          if (cartCount > 0)
                            Positioned(
                              top: context.rSize(-4),
                              right: context.rSize(-4),
                              child: Container(
                                width: badgeSize,
                                height: badgeSize,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                  border: Border.fromBorderSide(
                                    BorderSide(color: Colors.white, width: 2),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    '',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TopHeader extends StatelessWidget {
  final bool isHome;
  final String restaurantName;
  final String address;
  final String phone;
  final List<Section> sections;
  final String activeSectionId;
  final int cartCount;
  final Language lang;
  final ValueChanged<Language> onLanguageChanged;
  final VoidCallback onBack;
  final ValueChanged<String> onSectionSelected;
  final VoidCallback onOpenCart;
  final VoidCallback onSync;
  final bool showNavBar;
  final GlobalKey? phoneChipKey;
  final Map<String, GlobalKey>? sectionKeys;

  const TopHeader({
    super.key,
    required this.isHome,
    required this.restaurantName,
    required this.address,
    required this.phone,
    required this.sections,
    required this.activeSectionId,
    required this.cartCount,
    required this.lang,
    required this.onLanguageChanged,
    required this.onBack,
    required this.onSectionSelected,
    required this.onOpenCart,
    required this.onSync,
    this.showNavBar = true,
    this.phoneChipKey,
    this.sectionKeys,
  });

  @override
  Widget build(BuildContext context) {
    final isRtl = lang.isRtl;
    final screen = MediaQuery.sizeOf(context);
    // Slightly larger hero logo (was 156), scaled for screen width
    final double logoSize = (screen.width * 0.42).clamp(120.0, 200.0);
    const ringColor = Color(0xFFFFD166);
    final edgeH = context.rSize(16);
    final icon16 = context.rSize(16);
    final chipMaxWidth = screen.width - (edgeH * 2);
    final contentMaxWidth = Responsive.contentMaxWidth(context);
    final navBarHeight = context.rSize(64);

    Widget constrained(Widget child) {
      return Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: contentMaxWidth),
          child: child,
        ),
      );
    }

    return Column(
      children: [
        if (showNavBar)
          TopHeaderBar(
            height: navBarHeight,
            isHome: isHome,
            cartCount: cartCount,
            lang: lang,
            onLanguageChanged: onLanguageChanged,
            onBack: onBack,
            onOpenCart: onOpenCart,
          ),

        // Hero Section with Logo
        Container(
          padding: EdgeInsets.fromLTRB(
            edgeH,
            context.rSize(24),
            edgeH,
            context.rSize(20),
          ),
          decoration: const BoxDecoration(color: KetoTheme.bgMain),
          child: constrained(
            Column(
              children: [
                // Logo
                Container(
                  width: logoSize,
                  height: logoSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3A2218), Color(0xFF1F120B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: ringColor.withValues(alpha: 0.35),
                        blurRadius: 30,
                        spreadRadius: 2,
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 12),
                      ),
                    ],
                    border: Border.all(
                      color: ringColor,
                      width: context.rSize(3),
                    ),
                  ),
                  padding: EdgeInsets.all(context.rSize(4)),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.7),
                        width: context.rSize(2),
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/mazinlogo.jpeg',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: KetoTheme.bgMain,
                            child: Icon(
                              Icons.restaurant,
                              size: context.rSize(64),
                              color: KetoTheme.accent,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                SizedBox(height: context.rSize(16)),

                // Restaurant Name
                Text(
                  restaurantName,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: KetoTheme.primary,
                    fontSize: 36,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: context.rSize(16)),

                // Address and Phone
                Wrap(
                  spacing: context.rSize(12),
                  runSpacing: context.rSize(12),
                  alignment: WrapAlignment.center,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: chipMaxWidth),
                      child: Container(
                        key: phoneChipKey,
                        padding: EdgeInsets.symmetric(
                          horizontal: context.rSize(12),
                          vertical: context.rSize(8),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(
                            context.rSize(20),
                          ),
                          border: Border.all(
                            color: Colors.grey.withValues(alpha: 0.1),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: icon16,
                              color: KetoTheme.accent,
                            ),
                            SizedBox(width: context.rSize(6)),
                            Flexible(
                              child: Text(
                                address,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: chipMaxWidth),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.rSize(12),
                          vertical: context.rSize(8),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(
                            context.rSize(20),
                          ),
                          border: Border.all(
                            color: Colors.grey.withValues(alpha: 0.1),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.phone_outlined,
                              size: icon16,
                              color: KetoTheme.accent,
                            ),
                            SizedBox(width: context.rSize(6)),
                            Flexible(
                              child: Text(
                                phone,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                textDirection: TextDirection.ltr,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Section Tabs (wrap and smaller text; allow two-line labels)
        Container(
          padding: EdgeInsets.symmetric(vertical: context.rSize(12)),
          decoration: BoxDecoration(
            color: KetoTheme.bgMain.withValues(alpha: 0.95),
            border: Border(
              bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.1)),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: constrained(
            Wrap(
              alignment: WrapAlignment.center,
              spacing: context.rSize(8),
              runSpacing: context.rSize(8),
              children: sections.map((section) {
                final isSelected = section.id == activeSectionId;
                final icon = _sectionIcon(section.id);
                final chipPadding = EdgeInsets.symmetric(
                  horizontal: context.rSize(10),
                  vertical: context.rSize(4),
                );
                final chipFontSize = context.rSize(13);
                return ChoiceChip(
                  key: sectionKeys?[section.id],
                  label: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: context.rSize(120)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null)
                          Icon(
                            icon,
                            size: context.rSize(18),
                            color: isSelected
                                ? KetoTheme.accent
                                : KetoTheme.primary.withValues(alpha: 0.6),
                          ),
                        if (icon != null) SizedBox(width: context.rSize(6)),
                        Flexible(
                          child: _buildSectionLabel(
                            section.label(lang),
                            isSelected,
                            isRtl,
                            chipFontSize,
                          ),
                        ),
                      ],
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (_) => onSectionSelected(section.id),
                  backgroundColor: Colors.white,
                  selectedColor: KetoTheme.primary,
                  padding: chipPadding,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(context.rSize(22)),
                    side: BorderSide(
                      color: Colors.grey.withValues(
                        alpha: isSelected ? 0 : 0.1,
                      ),
                    ),
                  ),
                  elevation: isSelected ? 4 : 0,
                  shadowColor: Colors.black.withValues(alpha: 0.1),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionLabel(
    String label,
    bool isSelected,
    bool isRtl,
    double fontSize,
  ) {
    final color = isSelected
        ? KetoTheme.accent
        : KetoTheme.primary.withValues(alpha: 0.6);
    final style = TextStyle(
      fontWeight: FontWeight.w800,
      fontSize: fontSize,
      color: color,
    );

    // If the label contains spaces and is fairly long, attempt a safe split at a word boundary.
    if (label.contains(RegExp(r"\s+")) && label.length > 8) {
      // Prefer splitting near the middle at a space
      final mid = (label.length / 2).round();
      var splitIndex = label.lastIndexOf(' ', mid);
      if (splitIndex < 0) splitIndex = label.indexOf(' ', mid);
      if (splitIndex > 0) {
        final a = label.substring(0, splitIndex).trim();
        final b = label.substring(splitIndex + 1).trim();
        // Avoid producing an orphaned very short fragment (like a single-letter word) on its own line.
        if (a.length >= 2 && b.length >= 2) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(a, textAlign: TextAlign.center, style: style),
              Text(b, textAlign: TextAlign.center, style: style),
            ],
          );
        }
      }
    }

    // For single-word long labels, split into two balanced lines using grapheme clusters
    // to avoid orphaning a single final character. This works better for RTL scripts.
    final chars = Characters(label);
    if (!label.contains(RegExp(r"\s+")) && chars.length > 6) {
      final list = chars.toList();
      final mid = (list.length / 2).round();
      // Search for a split point near the middle ensuring both parts have >=2 clusters
      int split = -1;
      for (int i = mid; i >= 2; i--) {
        if (list.length - i >= 2) {
          split = i;
          break;
        }
      }
      if (split == -1) {
        for (int i = mid + 1; i < list.length - 1; i++) {
          if (i >= 2 && list.length - i >= 2) {
            split = i;
            break;
          }
        }
      }
      if (split > 0) {
        final a = list.sublist(0, split).join();
        final b = list.sublist(split).join();
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(a, textAlign: TextAlign.center, style: style),
            Text(b, textAlign: TextAlign.center, style: style),
          ],
        );
      }
    }

    // Fallback: normal text that can wrap up to 2 lines
    return Text(
      label,
      maxLines: 2,
      softWrap: true,
      overflow: TextOverflow.ellipsis,
      style: style,
      textAlign: TextAlign.center,
    );
  }

  IconData? _sectionIcon(String id) {
    switch (id) {
      case 'main':
        return Icons.restaurant_menu;
      case 'sweets':
        return Icons.cake_outlined;
      default:
        return null;
    }
  }
}

String _languageLabel(Language target, Language uiLang) {
  switch (uiLang) {
    case Language.ku:
      switch (target) {
        case Language.ku:
          return 'کوردی';
        case Language.ar:
          return 'عەرەبی';
        case Language.fa:
          return 'فارسی';
        case Language.en:
          return 'ئینگلێزی';
      }
    case Language.ar:
      switch (target) {
        case Language.ku:
          return 'الكردية';
        case Language.ar:
          return 'العربية';
        case Language.fa:
          return 'الفارسية';
        case Language.en:
          return 'الإنجليزية';
      }
    case Language.fa:
      switch (target) {
        case Language.ku:
          return 'کردی';
        case Language.ar:
          return 'عربی';
        case Language.fa:
          return 'فارسی';
        case Language.en:
          return 'انگلیسی';
      }
    case Language.en:
      switch (target) {
        case Language.ku:
          return 'kurdish';
        case Language.ar:
          return 'arabic';
        case Language.fa:
          return 'persian';
        case Language.en:
          return 'english';
      }
  }
}
