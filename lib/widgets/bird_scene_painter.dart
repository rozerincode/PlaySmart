import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../logic/bird_logic.dart';
import '../theme/bird_palette.dart';
import 'bird_sprites.dart';

/// Kuşun hareketinden türetilen, yalnızca görsel amaçlı durum.
///
/// Oyun kuralı değildir; kuşun gittiği yöne hafifçe eğilmesini ve gözlerinin
/// o yöne bakmasını sağlar. Ekran her karede [track] çağırır.
class BirdMotion {
  double _lastX = 0.5;

  /// Kuşun eğim açısı (radyan); sağa giderken pozitif.
  double tilt = 0;

  /// Kuşun baktığı yön (-1 sol … 1 sağ).
  double look = 0;

  /// Kuşun [x] konumunu ve geçen [seconds] süreyi işleyip eğimi yumuşatır.
  void track(double x, double seconds) {
    if (seconds <= 0) return;
    final velocity = (x - _lastX) / seconds;
    _lastX = x;
    final targetTilt = (velocity * 0.22).clamp(-0.35, 0.35);
    final targetLook = (velocity * 1.5).clamp(-1.0, 1.0);
    // Kare hızından bağımsız üstel yumuşatma.
    final k = 1 - math.exp(-seconds * 12);
    tilt += (targetTilt - tilt) * k;
    look += (targetLook - look) * k;
  }

  /// Yeni oyunda kuşu düz ve ortada başlatır.
  void reset([double x = 0.5]) {
    _lastX = x;
    tilt = 0;
    look = 0;
  }
}

/// Kuş Oyunu sahnesini tek bir tuvalde çizer: gökyüzü, bulutlar (koyu temada
/// yıldızlar), düşen nesneler, çimen şeridi ve kuş.
///
/// [sprites] yüklendiğinde kuş ve nesneler elle çizilmiş görsellerle basılır;
/// gökyüzü ve çimen ise ekranın arkasındaki illüstrasyondan gelir. Görseller
/// henüz çözülmemişken (ilk kareler, widget testleri) sahne vektörel
/// çizimlerle kurulur.
///
/// [logic] her karede değiştiği için painter doğrudan onu dinler
/// (`repaint`); böylece oyun döngüsü widget ağacını yeniden kurmadan yalnızca
/// bu katmanı yeniden çizer ve 60 fps akıcılık korunur. Bütün ölçüler tuval
/// boyutuna oranlıdır (FOG-1).
class BirdScenePainter extends CustomPainter {
  /// Yeni bir sahne çizer oluşturur.
  BirdScenePainter({
    required this.logic,
    required this.motion,
    required this.dark,
    this.sprites,
  }) : super(repaint: logic);

  /// Çizilen oyunun mantığı.
  final BirdLogic logic;

  /// Kuşun eğim/bakış durumu.
  final BirdMotion motion;

  /// Koyu tema kullanılıyorsa true.
  final bool dark;

  /// Elle çizilmiş görseller; null ise vektörel çizim kullanılır.
  final BirdSprites? sprites;

  /// Çimen şeridinin üst kenarı (oyun alanı yüksekliğine oranla).
  static const double groundTop = 0.9;

  /// Düşen nesnelerin çizim boyutunun çarpışma kutusuna oranı.
  static const double itemScale = 1.4;

  // Yıldızların sabit konumları (x, y, boyut, faz).
  static final List<List<double>> _stars = () {
    final random = math.Random(7);
    return List.generate(
      36,
      (_) => [
        random.nextDouble(),
        random.nextDouble() * 0.7,
        0.6 + random.nextDouble() * 1.2,
        random.nextDouble() * math.pi * 2,
      ],
    );
  }();

  // Bulutlar: (dikey konum, genişlik, hız, başlangıç fazı).
  static const List<List<double>> _clouds = [
    [0.12, 0.34, 0.010, 0.10],
    [0.24, 0.24, 0.018, 0.62],
    [0.40, 0.28, 0.007, 0.35],
    [0.58, 0.20, 0.014, 0.86],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = logic.elapsed.inMicroseconds / 1e6;
    final sprites = this.sprites;
    if (sprites == null) _paintSky(canvas, size, t);
    final unit = math.min(size.width, size.height);
    final itemRadius = unit * BirdLogic.itemSize * itemScale / 2;
    for (final item in logic.items) {
      final center = Offset(item.x * size.width, item.y * size.height);
      final angle = math.sin(t * 3 + item.id) * 0.3;
      if (sprites == null) {
        _paintItem(canvas, center, itemRadius, item.kind, angle);
      } else {
        _paintSprite(
          canvas,
          sprites.food(item.kind),
          center,
          itemRadius * 2,
          angle,
        );
      }
    }
    if (sprites == null) {
      _paintGround(canvas, size);
      _paintBird(canvas, size, t);
    } else {
      _paintBirdSprite(canvas, size, t, sprites);
    }
  }

  // ------------------------------------------------------------ Görseller --

  /// [image] görselini en boy oranını koruyarak [box] boyutlu kareye sığdırır
  /// ve [center] etrafında [angle] kadar döndürerek çizer.
  void _paintSprite(
    Canvas canvas,
    ui.Image image,
    Offset center,
    double box,
    double angle,
  ) {
    final scale = box / math.max(image.width, image.height);
    final w = image.width * scale;
    final h = image.height * scale;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  /// Kuşu ifadesine uygun görselle çizer; ayakları çimen çizgisine basar.
  void _paintBirdSprite(
    Canvas canvas,
    Size size,
    double t,
    BirdSprites sprites,
  ) {
    final image = sprites.bird(logic.mood);
    // Görselin yüksekliği kuşun çarpışma kutusundan biraz büyüktür; ayaklar
    // ve tüyler kutunun dışına taşar.
    final height = BirdLogic.birdHeight * size.height * 1.45;
    final width = height * image.width / image.height;
    final feet = groundTop * size.height + height * 0.04;
    final hop = logic.mood == BirdMood.happy
        ? -height * 0.08 * math.sin(t * 18).abs()
        : 0.0;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(logic.birdX * size.width, feet),
        width: width * 0.7,
        height: height * 0.1,
      ),
      Paint()..color = BirdPalette.shadow,
    );
    canvas
      ..save()
      ..translate(logic.birdX * size.width, feet + hop)
      ..rotate(motion.tilt)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(-width / 2, -height, width, height),
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  // ---------------------------------------------------------------- Sahne --

  void _paintSky(Canvas canvas, Size size, double t) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? BirdPalette.skyDark : BirdPalette.skyLight,
        ).createShader(rect),
    );

    if (dark) {
      final starPaint = Paint();
      for (final s in _stars) {
        final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 2 + s[3]));
        starPaint.color = BirdPalette.star.withValues(alpha: twinkle * 0.8);
        canvas.drawCircle(
          Offset(s[0] * size.width, s[1] * size.height),
          s[2] * size.width / 390,
          starPaint,
        );
      }
    }

    final cloudPaint = Paint()
      ..color = dark ? BirdPalette.cloudDark : BirdPalette.cloudLight;
    for (final c in _clouds) {
      final width = c[1] * size.width;
      // Bulut ekranın bir kenarından çıkıp diğerinden yeniden girer.
      final span = size.width + width * 2;
      final x = ((c[3] + t * c[2]) % 1.0) * span - width;
      _paintCloud(canvas, Offset(x, c[0] * size.height), width, cloudPaint);
    }
  }

  void _paintCloud(Canvas canvas, Offset center, double width, Paint paint) {
    final h = width * 0.32;
    // Parçalar tek yolda birleştirilir; yarı saydam bulutta üst üste binen
    // yerler koyulaşmaz.
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + Offset(0, h * 0.25),
            width: width,
            height: h,
          ),
          Radius.circular(h / 2),
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: center + Offset(-width * 0.2, 0),
          radius: h * 0.55,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: center + Offset(width * 0.1, -h * 0.2),
          radius: h * 0.75,
        ),
      );
    canvas.drawPath(path, paint);
  }

  void _paintGround(Canvas canvas, Size size) {
    final top = groundTop * size.height;
    final rect = Rect.fromLTRB(0, top, size.width, size.height);
    final colors = dark ? BirdPalette.grassDark : BirdPalette.grass;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect),
    );

    // Üst kenarda çimen yaprakları.
    final blade = Path();
    final step = size.width / 28;
    final bladeHeight = size.height * 0.018;
    for (var i = 0; i * step < size.width; i++) {
      final x = i * step;
      final h = bladeHeight * (0.55 + 0.45 * ((i * 37) % 5) / 4);
      blade
        ..moveTo(x, top + 1)
        ..lineTo(x + step / 2, top - h)
        ..lineTo(x + step, top + 1)
        ..close();
    }
    canvas.drawPath(blade, Paint()..color = colors.first);
  }

  // ------------------------------------------------------------------ Kuş --

  void _paintBird(Canvas canvas, Size size, double t) {
    final center = Offset(
      logic.birdX * size.width,
      BirdLogic.birdY * size.height,
    );
    final diameter = math.min(
      BirdLogic.birdWidth * size.width,
      BirdLogic.birdHeight * size.height,
    );
    final r = diameter / 2;
    final mood = logic.mood;

    // Yerdeki gölge.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, groundTop * size.height + r * 0.12),
        width: r * 1.5,
        height: r * 0.28,
      ),
      Paint()..color = BirdPalette.shadow,
    );

    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(motion.tilt);

    // Mutluyken hafifçe zıplar.
    if (mood == BirdMood.happy) {
      canvas.translate(0, -r * 0.12 * math.sin(t * 18).abs());
    }

    final ink = Paint()
      ..color = BirdPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.09;

    // Ayaklar.
    final feet = Paint()
      ..color = BirdPalette.beakShade
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.1;
    for (final side in const [-1.0, 1.0]) {
      canvas.drawLine(
        Offset(side * r * 0.25, r * 0.8),
        Offset(side * r * 0.3, r * 1.02),
        feet,
      );
    }

    // Kanatlar: normalde çırpar, mutluyken hızlı ve yukarıda, üzgünken
    // aşağı sarkık.
    final wingAngle = switch (mood) {
      BirdMood.neutral => -0.1 + math.sin(t * 12) * 0.25,
      BirdMood.happy => -0.55 + math.sin(t * 28) * 0.35,
      BirdMood.sad => 0.75,
    };
    final wingPaint = Paint()..color = BirdPalette.birdWing;
    for (final side in const [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(side * r * 0.72, r * 0.05)
        ..rotate(side * wingAngle)
        ..drawOval(
          Rect.fromCenter(
            center: Offset(side * r * 0.22, 0),
            width: r * 0.75,
            height: r * 0.42,
          ),
          wingPaint,
        )
        ..restore();
    }

    // Tepe tüyleri.
    final tuft = Paint()..color = BirdPalette.birdWing;
    for (final angle in const [-0.35, 0.25]) {
      canvas
        ..save()
        ..translate(0, -r * 0.92)
        ..rotate(angle)
        ..drawOval(
          Rect.fromCenter(
            center: Offset(0, -r * 0.12),
            width: r * 0.2,
            height: r * 0.4,
          ),
          tuft,
        )
        ..restore();
    }

    // Gövde.
    final body = Rect.fromCircle(center: Offset.zero, radius: r);
    canvas
      ..drawCircle(
        Offset.zero,
        r,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.45),
            radius: 0.95,
            colors: [BirdPalette.birdBodyLight, BirdPalette.birdBody],
          ).createShader(body),
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(0, r * 0.42),
          width: r * 1.15,
          height: r * 0.85,
        ),
        Paint()..color = BirdPalette.birdBelly,
      );

    // Yanaklar.
    final cheek = Paint()..color = BirdPalette.cheek;
    for (final side in const [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(side * r * 0.58, r * 0.14),
          width: r * 0.3,
          height: r * 0.18,
        ),
        cheek,
      );
    }

    // Gözler.
    final eyeR = r * 0.24;
    for (final side in const [-1.0, 1.0]) {
      final eye = Offset(side * r * 0.32, -r * 0.14);
      if (mood == BirdMood.happy) {
        // Kapalı, gülen gözler: "^ ^".
        canvas.drawPath(
          Path()
            ..moveTo(eye.dx - eyeR * 0.8, eye.dy + eyeR * 0.25)
            ..quadraticBezierTo(
              eye.dx,
              eye.dy - eyeR * 0.9,
              eye.dx + eyeR * 0.8,
              eye.dy + eyeR * 0.25,
            ),
          ink,
        );
        continue;
      }
      final pupilShift = Offset(
        motion.look * eyeR * 0.35,
        mood == BirdMood.sad ? eyeR * 0.3 : 0,
      );
      canvas
        ..drawCircle(eye, eyeR, Paint()..color = Colors.white)
        ..drawCircle(
          eye + pupilShift,
          eyeR * 0.58,
          Paint()..color = BirdPalette.ink,
        )
        ..drawCircle(
          eye + pupilShift + Offset(-eyeR * 0.2, -eyeR * 0.22),
          eyeR * 0.18,
          Paint()..color = Colors.white,
        );
      if (mood == BirdMood.sad) {
        // İçe doğru kalkık kaşlar.
        canvas.drawLine(
          eye + Offset(side * eyeR * 1.0, -eyeR * 1.1),
          eye + Offset(-side * eyeR * 0.7, -eyeR * 1.55),
          ink,
        );
      }
    }

    // Gaga.
    canvas
      ..drawPath(
        Path()
          ..moveTo(-r * 0.15, r * 0.04)
          ..lineTo(r * 0.15, r * 0.04)
          ..lineTo(0, r * 0.22)
          ..close(),
        Paint()..color = BirdPalette.beak,
      )
      ..drawPath(
        Path()
          ..moveTo(-r * 0.1, r * 0.16)
          ..lineTo(r * 0.1, r * 0.16)
          ..lineTo(0, r * (mood == BirdMood.happy ? 0.36 : 0.3))
          ..close(),
        Paint()..color = BirdPalette.beakShade,
      );

    if (mood == BirdMood.sad) {
      // Gözyaşı damlası.
      // Gözyaşı damlası: yuvarlak alt + sivri üst.
      final tear = Offset(-r * 0.4, r * 0.2);
      final drop = r * 0.09;
      final tearPaint = Paint()..color = BirdPalette.tear;
      canvas
        ..drawCircle(tear, drop, tearPaint)
        ..drawPath(
          Path()
            ..moveTo(tear.dx - drop, tear.dy)
            ..lineTo(tear.dx, tear.dy - drop * 2.4)
            ..lineTo(tear.dx + drop, tear.dy)
            ..close(),
          tearPaint,
        );
    }

    if (mood == BirdMood.happy) {
      // Parıltılar.
      final sparkle = Paint()..color = BirdPalette.sparkle;
      const spots = [
        [-1.15, -0.75, 0.0],
        [1.2, -0.55, 1.4],
        [0.85, -1.2, 2.6],
      ];
      for (final s in spots) {
        final scale = 0.6 + 0.4 * math.sin(t * 10 + s[2]).abs();
        _paintSparkle(
          canvas,
          Offset(s[0] * r, s[1] * r),
          r * 0.22 * scale,
          sparkle,
        );
      }
    }

    canvas.restore();
  }

  void _paintSparkle(Canvas canvas, Offset c, double size, Paint paint) {
    final w = size * 0.28;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - size)
        ..quadraticBezierTo(c.dx + w * 0.3, c.dy - w * 0.3, c.dx + size, c.dy)
        ..quadraticBezierTo(c.dx + w * 0.3, c.dy + w * 0.3, c.dx, c.dy + size)
        ..quadraticBezierTo(c.dx - w * 0.3, c.dy + w * 0.3, c.dx - size, c.dy)
        ..quadraticBezierTo(c.dx - w * 0.3, c.dy - w * 0.3, c.dx, c.dy - size)
        ..close(),
      paint,
    );
  }

  // ------------------------------------------------------ Düşen nesneler --

  void _paintItem(
    Canvas canvas,
    Offset center,
    double r,
    FoodKind kind,
    double angle,
  ) {
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle);
    switch (kind) {
      case FoodKind.worm:
        _paintWorm(canvas, r);
      case FoodKind.seed:
        _paintSeeds(canvas, r);
      case FoodKind.fruit:
        _paintApple(canvas, r);
      case FoodKind.stone:
        _paintStone(canvas, r);
      case FoodKind.trash:
        _paintCan(canvas, r);
    }
    canvas.restore();
  }

  void _paintWorm(Canvas canvas, double r) {
    final path = Path()
      ..moveTo(-r * 0.72, r * 0.3)
      ..cubicTo(-r * 0.35, -r * 0.55, r * 0.1, r * 0.75, r * 0.6, -r * 0.2);
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = BirdPalette.worm
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.46,
      )
      ..drawPath(
        path,
        Paint()
          ..color = BirdPalette.wormShade
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.06,
      );
    final head = Offset(r * 0.6, -r * 0.2);
    canvas
      ..drawCircle(head, r * 0.24, Paint()..color = BirdPalette.worm)
      ..drawCircle(
        head + Offset(r * 0.04, -r * 0.06),
        r * 0.08,
        Paint()..color = BirdPalette.ink,
      );
  }

  void _paintSeeds(Canvas canvas, double r) {
    final fill = Paint()..color = BirdPalette.seed;
    final line = Paint()
      ..color = BirdPalette.seedShade
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.07;
    const seeds = [
      [-0.38, 0.12, -0.6],
      [0.0, -0.18, 0.0],
      [0.38, 0.14, 0.6],
    ];
    for (final s in seeds) {
      canvas
        ..save()
        ..translate(s[0] * r, s[1] * r)
        ..rotate(s[2])
        ..drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 0.42,
            height: r * 0.8,
          ),
          fill,
        )
        ..drawLine(Offset(0, -r * 0.24), Offset(0, r * 0.24), line)
        ..restore();
    }
  }

  void _paintApple(Canvas canvas, double r) {
    final bounds = Rect.fromCircle(center: Offset(0, r * 0.1), radius: r * 0.9);
    final apple = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(-r * 0.27, r * 0.1), radius: r * 0.6),
      )
      ..addOval(
        Rect.fromCircle(center: Offset(r * 0.27, r * 0.1), radius: r * 0.6),
      );
    canvas
      ..drawLine(
        Offset(0, -r * 0.4),
        Offset(r * 0.1, -r * 0.82),
        Paint()
          ..color = BirdPalette.stem
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.12,
      )
      ..drawPath(
        apple,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.4),
            colors: [BirdPalette.apple, BirdPalette.appleShade],
          ).createShader(bounds),
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(-r * 0.35, -r * 0.12),
          width: r * 0.22,
          height: r * 0.34,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      )
      ..save()
      ..translate(r * 0.32, -r * 0.66)
      ..rotate(-0.5)
      ..drawOval(
        Rect.fromCenter(center: Offset.zero, width: r * 0.46, height: r * 0.22),
        Paint()..color = BirdPalette.leaf,
      )
      ..restore();
  }

  void _paintStone(Canvas canvas, double r) {
    const radii = [0.86, 0.74, 0.9, 0.7, 0.84, 0.76, 0.88, 0.72];
    final path = Path();
    for (var i = 0; i < radii.length; i++) {
      final a = i / radii.length * math.pi * 2;
      final p = Offset(math.cos(a), math.sin(a) * 0.8) * (radii[i] * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    final bounds = Rect.fromCircle(center: Offset.zero, radius: r);
    canvas
      ..drawPath(
        path,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.4),
            colors: [BirdPalette.stone, BirdPalette.stoneShade],
          ).createShader(bounds),
      )
      ..drawPath(
        path,
        Paint()
          ..color = BirdPalette.stoneShade
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = r * 0.08,
      )
      ..drawCircle(
        Offset(r * 0.25, r * 0.15),
        r * 0.12,
        Paint()..color = BirdPalette.stoneShade,
      )
      ..drawCircle(
        Offset(-r * 0.3, -r * 0.2),
        r * 0.08,
        Paint()..color = BirdPalette.stoneShade,
      );
  }

  void _paintCan(Canvas canvas, double r) {
    canvas.rotate(-0.35);
    final body = Rect.fromCenter(
      center: Offset.zero,
      width: r * 0.95,
      height: r * 1.5,
    );
    // Ezik gövde: kenarları içe kıvrık.
    final path = Path()
      ..moveTo(body.left, body.top)
      ..lineTo(body.right, body.top)
      ..lineTo(body.right - r * 0.12, body.center.dy - r * 0.05)
      ..lineTo(body.right, body.bottom)
      ..lineTo(body.left, body.bottom)
      ..lineTo(body.left + r * 0.1, body.center.dy + r * 0.08)
      ..close();
    canvas
      ..drawPath(path, Paint()..color = BirdPalette.can)
      ..drawRect(
        Rect.fromLTRB(
          body.left + r * 0.06,
          body.center.dy - r * 0.22,
          body.right - r * 0.06,
          body.center.dy + r * 0.18,
        ),
        Paint()..color = BirdPalette.canLabel,
      )
      ..drawOval(
        Rect.fromCenter(
          center: body.topCenter,
          width: body.width,
          height: r * 0.3,
        ),
        Paint()..color = BirdPalette.canLight,
      )
      ..drawLine(
        Offset(body.left + r * 0.2, body.top + r * 0.3),
        Offset(body.left + r * 0.2, body.bottom - r * 0.2),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.1,
      );
  }

  @override
  bool shouldRepaint(BirdScenePainter oldDelegate) =>
      oldDelegate.logic != logic ||
      oldDelegate.motion != motion ||
      oldDelegate.dark != dark ||
      oldDelegate.sprites != sprites;
}
