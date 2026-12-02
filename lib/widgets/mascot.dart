import 'package:material_ui/material_ui.dart';

import '../core/responsive.dart';
import '../theme/app_colors.dart';

/// Oyunlara eşlik eden elle çizim maskotlar.
///
/// Görseller yerel Stable Diffusion ile üretildi
/// (bkz. `tool/illustrations/README.md`).
enum MascotCharacter {
  /// Hızlı Matematik'in gözlüklü baykuşu.
  owl,

  /// 2048'in civcivi.
  chick,
}

/// Maskotun yüz ifadesi.
enum MascotMood {
  /// Bekliyor, düşünüyor.
  neutral,

  /// Seviniyor (doğru cevap, büyük birleşme).
  happy,

  /// Üzülüyor (yanlış cevap, oyun bitti).
  sad,
}

/// Bir maskotu ve isteğe bağlı konuşma balonunu gösterir.
///
/// İfade ([mood]) ya da [reactionKey] değiştikçe maskot küçük bir zıplamayla
/// yeni hâline geçer; böylece art arda iki doğru cevapta da tepki verir.
class Mascot extends StatelessWidget {
  /// Yeni bir maskot oluşturur.
  const Mascot({
    super.key,
    required this.character,
    required this.mood,
    required this.size,
    this.message,
    this.reactionKey,
  });

  /// Hangi karakter.
  final MascotCharacter character;

  /// Yüz ifadesi.
  final MascotMood mood;

  /// Maskot görselinin kenar uzunluğu (mantıksal piksel).
  final double size;

  /// Konuşma balonundaki metin; null ise balon gösterilmez.
  final String? message;

  /// Değiştiğinde maskot ifadesi aynı kalsa bile yeniden zıplar.
  final Object? reactionKey;

  /// [character] karakterinin [mood] ifadesindeki görselinin asset yolu.
  static String asset(MascotCharacter character, MascotMood mood) =>
      'assets/images/mascot/${character.name}_${mood.name}.webp';

  /// İfade değişince görsel bir kare boş kalmasın diye bütün ifadeleri
  /// önceden belleğe alır.
  static Future<void> precache(
    BuildContext context,
    MascotCharacter character,
  ) => Future.wait([
    for (final mood in MascotMood.values)
      precacheImage(AssetImage(asset(character, mood)), context),
  ]);

  @override
  Widget build(BuildContext context) {
    final picture = AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.elasticOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: Tween(begin: 0.8, end: 1.0).animate(animation),
        alignment: Alignment.bottomCenter,
        child: child,
      ),
      // Yalnızca en yeni görsel kalır; çıkan görsel üst üste binmez.
      layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
      child: Image.asset(
        asset(character, mood),
        key: ValueKey((mood, reactionKey)),
        width: size,
        height: size,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => SizedBox.square(dimension: size),
      ),
    );
    final text = message;
    if (text == null) return picture;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        picture,
        Flexible(child: _SpeechBubble(text: text)),
      ],
    );
  }
}

/// Soldan maskota doğru kuyruğu olan, mürekkep çerçeveli kâğıt balon.
class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final border = context.sp(2);
    final tail = context.sp(10);
    return CustomPaint(
      painter: _BubblePainter(
        radius: context.sp(14),
        tail: tail,
        stroke: border,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          tail + context.sp(12),
          context.sp(8),
          context.sp(12),
          context.sp(8),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            text,
            key: ValueKey(text),
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  const _BubblePainter({
    required this.radius,
    required this.tail,
    required this.stroke,
  });

  final double radius;
  final double tail;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromLTRBR(
      tail,
      0,
      size.width,
      size.height,
      Radius.circular(radius),
    );
    final midY = size.height / 2;
    final path = Path()
      ..addRRect(body)
      ..moveTo(tail + stroke, midY - tail * 0.7)
      ..lineTo(0, midY + tail * 0.2)
      ..lineTo(tail + stroke, midY + tail * 0.5)
      ..close();
    final outline = Path.combine(PathOperation.union, path, Path());
    canvas
      // Menü kartlarındaki gibi sert, kaydırılmış gölge.
      ..drawPath(
        outline.shift(Offset(stroke * 1.5, stroke * 1.5)),
        Paint()..color = AppColors.ink.withValues(alpha: 0.9),
      )
      ..drawPath(outline, Paint()..color = AppColors.paper)
      ..drawPath(
        outline,
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      old.radius != radius || old.tail != tail || old.stroke != stroke;
}
