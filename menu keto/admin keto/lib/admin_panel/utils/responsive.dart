import 'dart:math' as math;

import 'package:flutter/material.dart';

class Responsive {
  Responsive._();

  static const double _baseWidth =
      414.0; // Larger base = smaller UI on avg phones
  static const double _minScale = 0.7; // Allow smaller scaling for old phones
  static const double _maxScale = 1.1; // Restrict max size
  static const double _minTextScale = 0.7;
  static const double _maxTextScale = 1.1;
  static const double _tabletWidth = 600.0;
  static const double _desktopWidth = 1024.0;
  static const double _tvWidth = 1400.0;

  static double scaleForWidth(double width, {double? height}) {
    final raw = width / _baseWidth;
    var scale = raw.clamp(_minScale, _maxScale);
    if (height != null && width > 0) {
      final aspect = height / width;
      if (aspect > 2.1) {
        final factor = (2.1 / aspect).clamp(0.85, 1.0);
        scale = (scale * factor).clamp(_minScale, _maxScale);
      }
    }
    return scale;
  }

  static double textScaleForWidth(double width, {double? height}) {
    final raw = width / _baseWidth;
    var scale = raw.clamp(_minTextScale, _maxTextScale);
    if (height != null && width > 0) {
      final aspect = height / width;
      if (aspect > 2.1) {
        final factor = (2.1 / aspect).clamp(0.9, 1.0);
        scale = (scale * factor).clamp(_minTextScale, _maxTextScale);
      }
    }
    return scale;
  }

  static double scale(BuildContext context, double size) {
    final mediaSize = MediaQuery.sizeOf(context);
    return size * scaleForWidth(mediaSize.width, height: mediaSize.height);
  }

  static double dialogWidth(BuildContext context, double ideal) {
    final width = MediaQuery.sizeOf(context).width;
    return math.min(ideal, width * 0.95);
  }

  static double dialogHeight(BuildContext context, double ideal) {
    final height = MediaQuery.sizeOf(context).height;
    return math.min(ideal, height * 0.85); // Use more height
  }

  static int gridCountForWidth(
    BuildContext context, {
    double minItemWidth = 130, // Denser grid
    int minCount = 2, // Always at least 2 columns if possible
    int maxCount = 6,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final count = (width / minItemWidth).floor();
    return count.clamp(minCount, maxCount);
  }

  static bool isNarrow(BuildContext context) {
    return MediaQuery.sizeOf(context).width < 400;
  }

  static bool isTablet(BuildContext context) {
    return MediaQuery.sizeOf(context).shortestSide >= _tabletWidth;
  }

  static bool isDesktop(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= _desktopWidth;
  }

  static bool isTv(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= _tvWidth;
  }

  static double contentMaxWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= _tvWidth) return 1320;
    if (width >= _desktopWidth) return 1100;
    if (width >= 820) return 960;
    return width;
  }

  static double sidebarWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= _tvWidth) return 320;
    if (width >= _desktopWidth) return 300;
    return math.min(280.0, width * 0.85);
  }
}

extension ResponsiveContext on BuildContext {
  double rSize(double value) => Responsive.scale(this, value);
  bool get isNarrow => Responsive.isNarrow(this);
  bool get isTablet => Responsive.isTablet(this);
  bool get isDesktop => Responsive.isDesktop(this);
  bool get isTv => Responsive.isTv(this);
}
