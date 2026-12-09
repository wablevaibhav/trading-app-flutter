/// Money helpers. All amounts in the app are integer **paise** (1 ₹ = 100 paise),
/// so arithmetic is exact and there is never floating-point drift.
class Money {
  Money._();

  /// Formats [paise] as `₹1,23,456.78` using Indian digit grouping.
  static String format(int paise, {bool signed = false, bool symbol = true}) {
    final abs = paise.abs();
    final rupees = _group(abs ~/ 100);
    final frac = (abs % 100).toString().padLeft(2, '0');
    final sign = paise < 0 ? '-' : (signed && paise > 0 ? '+' : '');
    return '$sign${symbol ? '₹' : ''}$rupees.$frac';
  }

  /// `numerator / denominator` in basis points (1 bps = 0.01%), rounded half
  /// away from zero. Returns 0 when [denominator] is not positive.
  static int bps(int numerator, int denominator) {
    if (denominator <= 0) return 0;
    final scaled = numerator.abs() * 10000;
    final rounded = (scaled + denominator ~/ 2) ~/ denominator;
    return numerator < 0 ? -rounded : rounded;
  }

  static String formatBps(int bps, {bool signed = true}) {
    final abs = bps.abs();
    final body = '${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}%';
    if (bps < 0) return '-$body';
    return signed && bps > 0 ? '+$body' : body;
  }

  /// `value * numerator / denominator`, rounded half up, in integer math.
  static int mulDivRound(int value, int numerator, int denominator) =>
      (value * numerator + denominator ~/ 2) ~/ denominator;

  static String _group(int n) {
    final s = n.toString();
    if (s.length <= 3) return s;
    final head = s.substring(0, s.length - 3);
    final tail = s.substring(s.length - 3);
    final buf = StringBuffer();
    for (var i = 0; i < head.length; i++) {
      if (i > 0 && (head.length - i) % 2 == 0) buf.write(',');
      buf.write(head[i]);
    }
    return '$buf,$tail';
  }
}
