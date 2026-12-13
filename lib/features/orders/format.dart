/// Singkat angka rupiah seperti `rk` di mockup: 589000 → "589rb", 1250000 → "1,3jt".
String rk(int n) {
  if (n >= 1000000) {
    final v = n / 1000000;
    final s = (v * 10).round() / 10;
    final t = s == s.roundToDouble()
        ? s.round().toString()
        : s.toString().replaceAll('.', ',');
    return '${t}jt';
  }
  if (n >= 1000) return '${(n / 1000).round()}rb';
  return '$n';
}
