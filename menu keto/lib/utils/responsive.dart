import 'dart:math' as math;

import 'package:flutter/material.dart';

class Responsive {
  Responsive._();

  static const double _baseWidth = 390.0;
  static const double _minScale = 0.8;
  static const double _maxScale = 1.25;
  static const double _minTextScale = 0.8;
  static const double _maxTextScale = 1.2;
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
    return size * scaleForWidth(
      mediaSize.width,
      height: mediaSize.height,
    );
  }

  static double dialogWidth(BuildContext context, double ideal) {
    final width = MediaQuery.sizeOf(context).width;
    return math.min(ideal, width * 0.92);
  }

  static double dialogHeight(BuildContext context, double ideal) {
    final height = MediaQuery.sizeOf(context).height;
    return math.min(ideal, height * 0.72);
  }

  static int gridCountForWidth(
    BuildContext context, {
    double minItemWidth = 160,
    int minCount = 1,
    int maxCount = 4,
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
    if (width >= _tvWidth) return 1200;
    if (width >= _desktopWidth) return 980;
    if (width >= 820) return 860;
    return width;
  }
}

extension ResponsiveContext on BuildContext {
  double rSize(double value) => Responsive.scale(this, value);
  bool get isNarrow => Responsive.isNarrow(this);
  bool get isTablet => Responsive.isTablet(this);
  bool get isDesktop => Responsive.isDesktop(this);
  bool get isTv => Responsive.isTv(this);
}
