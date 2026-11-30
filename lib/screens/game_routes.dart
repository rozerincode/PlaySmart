import 'package:material_ui/material_ui.dart';

import '../models/game_id.dart';
import 'coming_soon_screen.dart';

/// Her oyunun hangi ekranla açılacağını belirleyen tek yer.
///
/// Bir oyun tamamlandığında yalnızca kendi satırı gerçek ekranla
/// değiştirilir, ör. `GameId.math => const MathScreen(),`. Her oyun ayrı
/// satırda olduğu için paralel PR'lar birbiriyle çakışmaz.
Widget gameScreenFor(GameId game) => switch (game) {
  GameId.game2048 => ComingSoonScreen(game: game),
  GameId.math => ComingSoonScreen(game: game),
  GameId.english => ComingSoonScreen(game: game),
  GameId.bird => ComingSoonScreen(game: game),
  GameId.alien => ComingSoonScreen(game: game),
};

/// [game] oyununun ekranına geçiş rotası.
Route<void> gameRoute(GameId game) =>
    MaterialPageRoute<void>(builder: (_) => gameScreenFor(game));
