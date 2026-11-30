/// Arayüzde gösterilen değerler için Türkçe biçimlendirme yardımcıları.
abstract final class Format {
  /// Skoru binlik ayırıcı olarak nokta kullanarak biçimlendirir.
  ///
  /// ```dart
  /// Format.score(1250);    // '1.250'
  /// Format.score(1000000); // '1.000.000'
  /// ```
  static String score(int value) {
    final digits = value.abs().toString();
    final buffer = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
