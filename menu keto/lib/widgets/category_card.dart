import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme.dart';
import '../utils/responsive.dart';
import '../widgets/app_image.dart';

class CategoryCard extends StatelessWidget {
  final Category category;
  final int itemCount;
  final Language lang;
  final Map<String, dynamic> strings;
  final VoidCallback onTap;

  const CategoryCard({
    super.key,
    required this.category,
    required this.itemCount,
    required this.lang,
    required this.strings,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = context.rSize(32);
    final pad = context.rSize(24);
    final icon = _categoryIcon(category.id);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: Colors.grey.shade100,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Stack(
            children: [
              // Background Image or Gradient
              Positioned.fill(
                child: category.image.isNotEmpty
                    ? AppImage(
                        source: category.image,
                        fit: BoxFit.cover,
                        placeholder: _buildPlaceholder(context, icon),
                        errorWidget: _buildPlaceholder(context, icon),
                      )
                    : _buildPlaceholder(context, icon),
              ),

              // Gradient Overlay
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.2),
                        Colors.black.withValues(alpha: 0.8),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),

              // Content
              Positioned(
                left: pad,
                right: pad,
                bottom: pad,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Item Count Badge
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.rSize(12),
                        vertical: context.rSize(6),
                      ),
                      decoration: BoxDecoration(
                        color: KetoTheme.accent.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$itemCount ${strings['itemsCount'] as String}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    SizedBox(height: context.rSize(12)),

                    // Category Name
                    _AdaptiveCategoryLabel(
                      label: category.label(lang),
                      baseStyle:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            fontSize: 24,
                            height: 1.2,
                          ) ??
                          const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            fontSize: 24,
                            height: 1.2,
                          ),
                      isRtl: lang.isRtl,
                    ),
                    SizedBox(height: context.rSize(8)),

                    // Accent Line (animates on hover)
                    Container(
                      height: context.rSize(4),
                      width: context.rSize(60),
                      decoration: BoxDecoration(
                        color: KetoTheme.accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context, IconData? icon) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            KetoTheme.accent.withValues(alpha: 0.1),
            KetoTheme.primary.withValues(alpha: 0.05),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          icon ?? Icons.restaurant_menu,
          size: context.rSize(64),
          color: Colors.grey.shade300,
        ),
      ),
    );
  }

  IconData? _categoryIcon(String id) {
    switch (id) {
      case 'soup':
        return Icons.soup_kitchen;
      case 'salads':
        return Icons.eco;
      case 'appetizers':
        return Icons.tapas;
      case 'grilled':
        return Icons.outdoor_grill;
      case 'main_dishes':
        return Icons.restaurant;
      case 'burger':
        return Icons.lunch_dining;
      case 'pizza':
        return Icons.local_pizza;
      case 'market':
        return Icons.storefront;
      case 'drinks':
        return Icons.local_cafe;
      case 'sweets':
        return Icons.cake;
      case 'ice_cream':
        return Icons.icecream;
      default:
        return null;
    }
  }
}

class _AdaptiveCategoryLabel extends StatelessWidget {
  final String label;
  final TextStyle baseStyle;
  final bool isRtl;

  const _AdaptiveCategoryLabel({
    required this.label,
    required this.baseStyle,
    required this.isRtl,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final textScaler = MediaQuery.textScalerOf(context);

        final display =
            label.contains(RegExp(r"\s+")) ? label.replaceAll(RegExp(r"\s+"), '\u00A0') : label;
        final sizes = [24.0, 22.0, 20.0, 18.0, 16.0, 14.0, 12.0, 10.0];

        for (final size in sizes) {
          final fitStyle = baseStyle.copyWith(fontSize: size);
          final tp = TextPainter(
            text: TextSpan(text: display, style: fitStyle),
            maxLines: 1,
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            textScaler: textScaler,
          );
          tp.layout(minWidth: 0, maxWidth: maxWidth);
          if (!tp.didExceedMaxLines && tp.width <= maxWidth) {
            return Text(
              display,
              style: fitStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              textScaler: textScaler,
            );
          }
        }

        // Fallback: smallest size with ellipsis if nothing fits
        final fallbackStyle = baseStyle.copyWith(fontSize: sizes.last);
        return Text(
          display,
          style: fallbackStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          textScaler: textScaler,
        );
      },
    );
  }
}
