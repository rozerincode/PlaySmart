import 'package:flutter_test/flutter_test.dart';
import 'package:playsmart/core/format.dart';

void main() {
  group('Format.score', () {
    test('binlik ayırıcı olarak nokta kullanır', () {
      expect(Format.score(0), '0');
      expect(Format.score(7), '7');
      expect(Format.score(999), '999');
      expect(Format.score(1000), '1.000');
      expect(Format.score(1250), '1.250');
      expect(Format.score(65536), '65.536');
      expect(Format.score(1000000), '1.000.000');
    });

    test('negatif değerleri doğru biçimlendirir', () {
      expect(Format.score(-5), '-5');
      expect(Format.score(-1250), '-1.250');
    });
  });
}
