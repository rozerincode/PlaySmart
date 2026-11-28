import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Ekran boyutuna oranlı ölçü yardımcıları (FOG-1).
///
/// Figma tasarımı 390 x 844 çerçevesinde yapılır. Tasarımdaki piksel değerleri
/// koda doğrudan yazılmaz; bu yardımcılarla ekran boyutuna oranlanır.
///
/// ```dart
/// SizedBox(height: context.hp(0.02));   // ekran yüksekliğinin %2'si
/// Text('Skor', style: TextStyle(fontSize: context.sp(18)));
/// ```
extension Responsive on BuildContext {
  /// Figma çerçevesinin referans genişliği.
  static const double designWidth = 390;

  /// Ekranın mantıksal boyutu.
  Size get screenSize => MediaQuery.sizeOf(this);

  /// Ekran genişliğinin [fraction] katı.
  double wp(double fraction) => screenSize.width * fraction;

  /// Ekran yüksekliğinin [fraction] katı.
  double hp(double fraction) => screenSize.height * fraction;

  /// Figma'daki [designPx] değerini mevcut ekran genişliğine ölçekler.
  ///
  /// Tablet gibi geniş ekranlarda aşırı büyümeyi önlemek için ölçek 1.4 ile
  /// sınırlandırılmıştır.
  double sp(double designPx) =>
      designPx * math.min(screenSize.width / designWidth, 1.4);
}
