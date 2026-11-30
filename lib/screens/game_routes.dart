import 'package:material_ui/material_ui.dart';

import '../logic/math_logic.dart';
import '../models/game_id.dart';
import '../models/word_pair.dart';
import 'bird_screen.dart';
import 'coming_soon_screen.dart';
import 'english_screen.dart';
import 'game_2048_screen.dart';
import 'math_screen.dart';

/// Her oyunun hangi ekranla açılacağını belirleyen tek yer.
///
/// Bir oyun tamamlandığında yalnızca kendi satırı gerçek ekranla
/// değiştirilir, ör. `GameId.math => const MathScreen(),`. Her oyun ayrı
/// satırda olduğu için paralel PR'lar birbiriyle çakışmaz.
///
/// [category] yalnızca İngilizce Kelime oyununda kullanılır (null = karışık).
/// [difficulty] yalnızca Hızlı Matematik'te kullanılır (null = Orta).
Widget gameScreenFor(
  GameId game, {
  WordCategory? category,
  MathDifficulty? difficulty,
}) => switch (game) {
  GameId.game2048 => const Game2048Screen(),
  GameId.math => MathScreen(difficulty: difficulty ?? MathDifficulty.medium),
  GameId.english => EnglishScreen(category: category),
  GameId.bird => const BirdScreen(),
  GameId.alien => ComingSoonScreen(game: game),
};

/// [game] oyununun ekranına geçiş rotası.
Route<void> gameRoute(
  GameId game, {
  WordCategory? category,
  MathDifficulty? difficulty,
}) => MaterialPageRoute<void>(
  builder: (_) =>
      gameScreenFor(game, category: category, difficulty: difficulty),
);
