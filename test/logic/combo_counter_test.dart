import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/logic/combo_counter.dart';

void main() {
  group('ComboCounter', () {
    test('başlangıçta seri 0 ve çarpan x1', () {
      final combo = ComboCounter();
      expect(combo.streak, 0);
      expect(combo.bestStreak, 0);
      expect(combo.multiplier, 1);
    });

    test('çarpan eşikleri: 1-2 → x1, 3-5 → x2, 6+ → x3', () {
      expect(
        [for (var s = 0; s <= 8; s++) ComboCounter.multiplierFor(s)],
        [1, 1, 1, 2, 2, 2, 3, 3, 3],
      );
    });

    test('hit çarpanlı puan döner; üçüncü doğru x2 kazanır', () {
      final combo = ComboCounter();
      final gained = [for (var i = 0; i < 7; i++) combo.hit(10)];
      expect(gained, [10, 10, 20, 20, 20, 30, 30]);
      expect(combo.streak, 7);
    });

    test('miss seriyi sıfırlar ama en uzun seri korunur', () {
      final combo = ComboCounter()
        ..hit(10)
        ..hit(10)
        ..hit(10)
        ..miss();
      expect(combo.streak, 0);
      expect(combo.multiplier, 1);
      expect(combo.bestStreak, 3);
      expect(combo.hit(10), 10);
    });

    test('reset her şeyi sıfırlar', () {
      final combo = ComboCounter()
        ..hit(10)
        ..hit(10)
        ..reset();
      expect(combo.streak, 0);
      expect(combo.bestStreak, 0);
    });
  });
}
