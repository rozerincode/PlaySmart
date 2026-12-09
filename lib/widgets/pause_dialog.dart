import 'package:material_ui/material_ui.dart';

import '../audio/sounds.dart';
import '../controllers/audio_controller.dart';
import '../core/format.dart';
import '../core/responsive.dart';
import '../models/game_id.dart';

/// Duraklatma penceresinde oyuncunun seçebileceği eylemler.
enum PauseAction {
  /// Oyuna kalındığı yerden devam et.
  resume,

  /// Oyunu sıfırdan başlat.
  restart,

  /// Oyunu bırakıp ana menüye dön.
  exit,
}

/// Duraklatma penceresini gösterir ve oyuncunun seçimini döner (FG-4, FG-5).
///
/// Pencere dışına dokunmak pencereyi kapatmaz. Android geri tuşuyla
/// kapatılırsa [PauseAction.resume] döner. [fromBackground] true ise
/// uygulamanın arka plana alındığı için durduğu bilgisi de gösterilir.
///
/// Çağıran ekran, pencereyi açmadan önce oyun zamanlayıcısını durdurmalı ve
/// dönen eyleme göre devam ettirmeli, yeniden başlatmalı ya da çıkmalıdır:
///
/// ```dart
/// _logic.pause();
/// final action = await showPauseDialog(
///   context,
///   game: GameId.math,
///   score: _logic.score,
/// );
/// if (!mounted) return;
/// switch (action) {
///   case PauseAction.resume:
///     _logic.resume();
///   case PauseAction.restart:
///     _restart();
///   case PauseAction.exit:
///     Navigator.pop(context);
/// }
/// ```
Future<PauseAction> showPauseDialog(
  BuildContext context, {
  required GameId game,
  required int score,
  bool fromBackground = false,
}) async {
  context.playSfx(Sfx.pause);
  final action = await showDialog<PauseAction>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        PauseDialog(game: game, score: score, fromBackground: fromBackground),
  );
  if (action == PauseAction.restart && context.mounted) {
    AudioController.maybeOf(context)?.restartMusic();
  }
  return action ?? PauseAction.resume;
}

/// "Oyun Duraklatıldı" penceresi (Figma §8.2).
///
/// Doğrudan kullanmak yerine [showPauseDialog] tercih edilmelidir.
class PauseDialog extends StatelessWidget {
  /// Yeni bir duraklatma penceresi oluşturur.
  const PauseDialog({
    required this.game,
    required this.score,
    this.fromBackground = false,
    super.key,
  });

  /// Duraklatılan oyun; simge ve buton rengi buradan gelir.
  final GameId game;

  /// Oyuncunun o anki skoru.
  final int score;

  /// Oyun, uygulama arka plana alındığı için durduysa true.
  final bool fromBackground;

  /// Arka plana alınma durumunda gösterilen bilgi metni.
  static const String backgroundNote =
      'Uygulama arka plana alındığı için oyun durduruldu.';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gap = context.sp(12);

    return AlertDialog(
      // Küçük ekranda ve büyük yazıda içerik sığmazsa kaydırılır (FOG-1).
      scrollable: true,
      icon: Container(
        width: context.sp(64),
        height: context.sp(64),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: game.linearGradient,
        ),
        child: Icon(
          Icons.pause_rounded,
          color: Colors.white,
          size: context.sp(36),
        ),
      ),
      title: const Text('Oyun Duraklatıldı'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Skorun: ${Format.score(score)}',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (fromBackground) ...[
            SizedBox(height: gap),
            Text(
              backgroundNote,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          SizedBox(height: gap * 2),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: game.color,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, PauseAction.resume),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Devam Et'),
          ),
          SizedBox(height: gap),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context, PauseAction.restart),
            icon: const Icon(Icons.replay_rounded),
            label: const Text('Yeniden Başlat'),
          ),
          SizedBox(height: gap / 2),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, PauseAction.exit),
            child: const Text('Ana Menüye Dön'),
          ),
        ],
      ),
    );
  }
}
