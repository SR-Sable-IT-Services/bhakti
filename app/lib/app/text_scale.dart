import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The system text scaler with the app's own "Text size" factor on top.
///
/// The result never goes beyond twice the base size (the largest setting the
/// layouts are tested at), unless the phone's own setting is already larger.
class ExtraTextScaler extends TextScaler {
  const ExtraTextScaler(this.base, this.factor);

  final TextScaler base;
  final double factor;

  /// The most the app's own setting may push text to.
  static const double maxScale = 2;

  @override
  double scale(double fontSize) {
    final system = base.scale(fontSize);
    return math.max(system, math.min(system * factor, fontSize * maxScale));
  }

  @override
  double get textScaleFactor => scale(1);
}
