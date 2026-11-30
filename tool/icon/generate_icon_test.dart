// Uygulama ikonunu kodla çizip PNG olarak üretir (Figma prompt 0.2).
//
// Çalıştırma:
//   flutter test --update-goldens tool/icon/generate_icon_test.dart
//   dart run flutter_launcher_icons
//
// Üretilen dosyalar `assets/icon/` altına yazılır. Bu dosya normal test
// paketine (test/) dahil değildir; yalnızca ikon değiştirileceğinde çalıştırılır.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/theme/app_colors.dart';

/// İkonun katmanları.
enum _Layer {
  /// Gradyan zemin + simge (iOS ve eski Android).
  full,

  /// Yalnızca zemin (Android uyarlanabilir ikon arka planı).
  background,

  /// Saydam zemin üzerinde simge, güvenli alanda (Android ön plan).
  foreground,
}

/// Ampul içinde "oynat" üçgeni ve köşede sarı bir parıltı: akıl + oyun.
class _IconPainter extends CustomPainter {
  const _IconPainter(this.layer);

  final _Layer layer;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    if (layer != _Layer.foreground) {
      final rect = Offset.zero & size;
      canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.brand, AppColors.brandDeep],
          ).createShader(rect),
      );
    }
    if (layer == _Layer.background) return;

    // Uyarlanabilir ikonda flutter_launcher_icons ön plana her kenardan %16
    // boşluk ekler; simge bu boşlukla birlikte %66'lık güvenli alanda kalır.
    final scale = layer == _Layer.foreground ? 0.84 : 0.78;
    canvas
      ..save()
      ..translate(s * (1 - scale) / 2, s * (1 - scale) / 2)
      ..scale(scale);
    _paintGlyph(canvas, s);
    canvas.restore();
  }

  void _paintGlyph(Canvas canvas, double s) {
    final white = Paint()..color = const Color(0xFFFFFFFF);
    final shadow = Paint()
      ..color = const Color(0x40000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02);

    // Ampul gövdesi: daire + aşağı doğru daralan boyun.
    final center = Offset(s * 0.5, s * 0.42);
    final radius = s * 0.3;
    final bulb = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius))
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(s * 0.5, s * 0.7),
            width: s * 0.3,
            height: s * 0.14,
          ),
          Radius.circular(s * 0.04),
        ),
      );
    canvas
      ..drawPath(bulb.shift(Offset(0, s * 0.015)), shadow)
      ..drawPath(bulb, white);

    // Duy (iki yuvarlak şerit).
    for (final (y, w) in [(0.8, 0.26), (0.865, 0.2)]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(s * 0.5, s * y),
            width: s * w,
            height: s * 0.045,
          ),
          Radius.circular(s * 0.025),
        ),
        white,
      );
    }

    // Ampulün içinde gradyanlı "oynat" üçgeni (köşeleri yuvarlatılmış).
    final tri = _roundedTriangle([
      Offset(s * 0.43, s * 0.3),
      Offset(s * 0.63, s * 0.42),
      Offset(s * 0.43, s * 0.54),
    ], s * 0.03);
    final triRect = tri.getBounds();
    canvas.drawPath(
      tri,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brand, AppColors.brandDeep],
        ).createShader(triRect),
    );

    // Sağ üstte dört köşeli sarı parıltı.
    _drawSparkle(canvas, Offset(s * 0.83, s * 0.15), s * 0.09);
    _drawSparkle(canvas, Offset(s * 0.17, s * 0.27), s * 0.045);
  }

  void _drawSparkle(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final len = i.isEven ? r : r * 0.28;
      final p = c + Offset(math.cos(angle), math.sin(angle)) * len;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = AppColors.accent);
  }

  Path _roundedTriangle(List<Offset> pts, double r) {
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final prev = pts[(i - 1 + pts.length) % pts.length];
      final cur = pts[i];
      final next = pts[(i + 1) % pts.length];
      final a = cur + (prev - cur) / (prev - cur).distance * r;
      final b = cur + (next - cur) / (next - cur).distance * r;
      i == 0 ? path.moveTo(a.dx, a.dy) : path.lineTo(a.dx, a.dy);
      path.quadraticBezierTo(cur.dx, cur.dy, b.dx, b.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_IconPainter oldDelegate) => oldDelegate.layer != layer;
}

void main() {
  for (final (layer, file) in [
    (_Layer.full, 'icon.png'),
    (_Layer.background, 'icon_background.png'),
    (_Layer.foreground, 'icon_foreground.png'),
  ]) {
    testWidgets('ikon: $file', (tester) async {
      tester.view
        ..physicalSize = const Size(1024, 1024)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        RepaintBoundary(
          child: CustomPaint(
            size: const Size(1024, 1024),
            painter: _IconPainter(layer),
          ),
        ),
      );
      await expectLater(
        find.byType(RepaintBoundary).first,
        matchesGoldenFile('../../assets/icon/$file'),
      );
    });
  }
}
