import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import '../utils/responsive.dart';

/// Helper widget for multilingual form sections with tabs.
class LanguageTabs extends StatelessWidget {
  final Map<Language, Widget> children;

  /// Optional fixed height for the TabBarView.
  final double? height;

  const LanguageTabs({
    super.key,
    required this.children,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final langs = Language.values;
    final viewHeight = height ?? Responsive.dialogHeight(context, 240);
    return DefaultTabController(
      length: langs.length,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            indicatorColor: KetoTheme.primary,
            labelColor: KetoTheme.primary,
            tabs: langs
                .map(
                  (lang) => Tab(text: _langLabel(lang)),
                )
                .toList(),
          ),
          SizedBox(height: context.rSize(8)),
          SizedBox(
            height: viewHeight,
            child: TabBarView(
              children: langs
                  .map(
                    (lang) => Padding(
                      padding: EdgeInsets.only(top: context.rSize(4)),
                      child: children[lang] ?? const SizedBox.shrink(),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  String _langLabel(Language lang) {
    switch (lang) {
      case Language.ku:
        return 'KU';
      case Language.ar:
        return 'AR';
      case Language.fa:
        return 'FA';
      case Language.en:
        return 'EN';
    }
  }
}

