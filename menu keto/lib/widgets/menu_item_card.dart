import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import '../widgets/app_image.dart';
import '../utils/responsive.dart';

class MenuItemCard extends StatelessWidget {
  final MenuItem item;
  final Language lang;
  final Map<String, dynamic> strings;
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const MenuItemCard({
    super.key,
    required this.item,
    required this.lang,
    required this.strings,
    required this.quantity,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final priceLabel = _priceLabel();
    final cardRadius = context.rSize(30);
    final imageRadius = context.rSize(24);
    final pad = context.rSize(14);
    final padBottom = context.rSize(22);
    final gap12 = context.rSize(12);
    final gap14 = context.rSize(14);
    final isCompact = context.isNarrow;
    final screen = MediaQuery.sizeOf(context);
    final isTall = screen.height / screen.width > 2.1;
    final imageAspect = isTall ? 1.6 : 1.25;
    final nameStyle =
        Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: KetoTheme.primary,
            ) ??
        const TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 20,
          color: KetoTheme.primary,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(cardRadius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: isCompact ? 14 : 22,
                offset: Offset(0, isCompact ? 6 : 10),
              ),
            ],
          ),
          padding: EdgeInsets.fromLTRB(pad, pad, pad, padBottom),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(imageRadius),
                child: AspectRatio(
                  aspectRatio: imageAspect,
                  child: Container(
                    color: Colors.white,
                    child: item.image.isNotEmpty
                        ? AppImage(
                            source: item.image,
                            fit: BoxFit.cover,
                            placeholder: _buildImagePlaceholder(context),
                            errorWidget: _buildImagePlaceholder(context),
                          )
                        : _buildImagePlaceholder(context),
                  ),
                ),
              ),
              Positioned(
                bottom: context.rSize(8),
                left: lang.isRtl ? null : context.rSize(12),
                right: lang.isRtl ? context.rSize(12) : null,
                child: _PriceBadge(label: priceLabel),
              ),
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _showItemDetails(context),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: gap14),
        LayoutBuilder(
          builder: (context, constraints) {
            final controls = quantity > 0
                ? _QuantityControls(
                    quantity: quantity,
                    onAdd: onAdd,
                    onRemove: onRemove,
                  )
                : _AddButton(onTap: onAdd);
            final isNarrow = constraints.maxWidth < context.rSize(280);
            final nameText = Text(
              item.name(lang),
              textAlign: lang.isRtl ? TextAlign.right : TextAlign.left,
              style: nameStyle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            );

            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  nameText,
                  SizedBox(height: context.rSize(8)),
                  Align(
                    alignment:
                        lang.isRtl ? Alignment.centerLeft : Alignment.centerRight,
                    child: controls,
                  ),
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
              children: [
                Expanded(child: nameText),
                SizedBox(width: gap12),
                controls,
              ],
            );
          },
        ),
      ],
    );
  }

  String _formatPrice(double price) {
    final raw = price.toStringAsFixed(0);
    return raw.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  String _priceLabel() {
    final currency = strings['currency'] ?? 'IQD';
    return lang.isRtl
        ? '${_formatPrice(item.price)} $currency'
        : '$currency ${_formatPrice(item.price)}';
  }

  Widget _buildImagePlaceholder(BuildContext context) {
    return Container(
      color: KetoTheme.bgMain,
      child: Center(
        child: Text(
          item.emoji ?? _firstCharacter(item.name(lang)),
          style: const TextStyle(fontSize: 32),
        ),
      ),
    );
  }

  String _firstCharacter(String value) {
    if (value.isEmpty) return '?';
    return value.substring(0, 1);
  }

  void _showItemDetails(BuildContext context) {
    final translation = item.translations[lang] ?? item.translations[Language.en];
    final priceLabel = _priceLabel();
    final description = translation?.description ?? '';
    final ingredientsRaw = translation?.ingredients ?? '';
    final ingredients = ingredientsRaw
        .split(RegExp(r'[,\n]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SafeArea(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(context.rSize(28)),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 18,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            padding: EdgeInsets.fromLTRB(
              context.rSize(16),
              context.rSize(16),
              context.rSize(16),
              context.rSize(24),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                    lang.isRtl ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment:
                        lang.isRtl ? MainAxisAlignment.start : MainAxisAlignment.end,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(context.rSize(20)),
                    child: AspectRatio(
                      aspectRatio: 1.2,
                      child: item.image.isNotEmpty
                          ? AppImage(
                              source: item.image,
                              fit: BoxFit.contain,
                              placeholder: _buildImagePlaceholder(context),
                              errorWidget: _buildImagePlaceholder(context),
                            )
                          : _buildImagePlaceholder(context),
                    ),
                  ),
                  SizedBox(height: context.rSize(16)),
                  Text(
                    item.name(lang),
                    textAlign: lang.isRtl ? TextAlign.right : TextAlign.left,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: KetoTheme.primary,
                        ),
                  ),
                  SizedBox(height: context.rSize(10)),
                  if (description.isNotEmpty)
                    Text(
                      description,
                      textAlign: lang.isRtl ? TextAlign.right : TextAlign.left,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey.shade700,
                            height: 1.5,
                          ),
                    ),
                  if (description.isNotEmpty)
                    SizedBox(height: context.rSize(12)),
                  if (ingredients.isNotEmpty) ...[
                    Text(
                      strings['ingredients'] as String,
                      textAlign: lang.isRtl ? TextAlign.right : TextAlign.left,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: KetoTheme.primary,
                          ),
                    ),
                    SizedBox(height: context.rSize(8)),
                    Wrap(
                      spacing: context.rSize(8),
                      runSpacing: context.rSize(8),
                      alignment: lang.isRtl ? WrapAlignment.end : WrapAlignment.start,
                      children: ingredients
                          .map(
                            (e) => Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: context.rSize(10),
                                vertical: context.rSize(6),
                              ),
                              decoration: BoxDecoration(
                                color: KetoTheme.bgMain,
                                borderRadius: BorderRadius.circular(
                                  context.rSize(12),
                                ),
                                border: Border.all(
                                  color: Colors.grey.withValues(alpha: 0.12),
                                ),
                              ),
                              child: Text(
                                e,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: KetoTheme.primary,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    SizedBox(height: context.rSize(12)),
                  ],
                  Text(
                    '${strings['itemPrice'] as String}: $priceLabel',
                    textAlign: lang.isRtl ? TextAlign.right : TextAlign.left,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: KetoTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PriceBadge extends StatelessWidget {
  final String label;

  const _PriceBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.rSize(14),
        vertical: context.rSize(10),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(context.rSize(14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w900,
          color: KetoTheme.primary,
          fontSize: 16,
          height: 1,
        ),
      ),
    );
  }
}

class _QuantityControls extends StatelessWidget {
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _QuantityControls({
    required this.quantity,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(context.rSize(18)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        horizontal: context.rSize(10),
        vertical: context.rSize(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoundIcon(
            icon: Icons.remove,
            isPrimary: false,
            onTap: onRemove,
          ),
          SizedBox(width: context.rSize(12)),
          Text(
            '$quantity',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: KetoTheme.primary,
            ),
          ),
          SizedBox(width: context.rSize(12)),
          _RoundIcon(
            icon: Icons.add,
            isPrimary: true,
            onTap: onAdd,
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _RoundIcon(
      icon: Icons.add,
      isPrimary: true,
      onTap: onTap,
      size: 46,
    );
  }
}

class _RoundIcon extends StatelessWidget {
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;
  final double size;

  const _RoundIcon({
    required this.icon,
    required this.isPrimary,
    required this.onTap,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final scaledSize = context.rSize(size);
    final iconSize = scaledSize * 0.5;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: scaledSize,
          height: scaledSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isPrimary ? KetoTheme.primary : Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: isPrimary ? KetoTheme.primary : Colors.grey.withValues(alpha: 0.12),
            ),
          ),
          child: Icon(
            icon,
            color: isPrimary ? KetoTheme.accent : KetoTheme.primary,
            size: iconSize,
          ),
        ),
      ),
    );
  }
}
