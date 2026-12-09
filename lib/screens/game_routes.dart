import 'package:material_ui/material_ui.dart';

import '../audio/sounds.dart';
import '../controllers/audio_controller.dart';
import '../logic/math_logic.dart';
import '../models/game_id.dart';
import '../models/word_pair.dart';
import 'alien_screen.dart';
import 'bird_screen.dart';
import 'english_screen.dart';
import 'game_2048_screen.dart';
import 'math_screen.dart';

/// Her oyunun hangi ekranla açılacağını belirleyen tek yer.
///
/// Beş oyunun hepsi burada kendi ekranına eşlenir; yeni bir oyun eklendiğinde
/// `switch` tamamlanmadığı için derleyici uyarır.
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
  GameId.alien => const AlienScreen(),
};

/// [game] oyununun ekranına geçiş rotası.
///
/// Oyun açık kaldığı sürece oyun müziği çalar; çıkınca menü müziği döner.
Route<void> gameRoute(
  GameId game, {
  WordCategory? category,
  MathDifficulty? difficulty,
}) => MaterialPageRoute<void>(
  builder: (_) => BackgroundMusic(
    track: MusicTrack.game,
    child: gameScreenFor(game, category: category, difficulty: difficulty),
  ),
);
