import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/models/game_score.dart';

void main() {
  final score = GameScore(
    gameId: 'math',
    score: 120,
    playedAt: DateTime.utc(2026, 11, 28, 14, 30),
    durationSeconds: 75,
  );

  group('GameScore', () {
    test('toJson / fromJson gidiş-dönüşte aynı nesneyi üretir', () {
      expect(GameScore.fromJson(score.toJson()), score);
    });

    test('eksik alan FormatException fırlatır', () {
      final json = score.toJson()..remove('score');
      expect(() => GameScore.fromJson(json), throwsFormatException);
    });

    test('hatalı tür FormatException fırlatır', () {
      final json = score.toJson()..['durationSeconds'] = '75';
      expect(() => GameScore.fromJson(json), throwsFormatException);
    });

    test('bozuk tarih FormatException fırlatır', () {
      final json = score.toJson()..['playedAt'] = 'dün';
      expect(() => GameScore.fromJson(json), throwsFormatException);
    });
  });
}
