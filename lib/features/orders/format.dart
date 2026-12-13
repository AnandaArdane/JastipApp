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

/// Pisah ribuan dengan titik: 589000 → "589.000".
String groupThousands(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return n < 0 ? '-$b' : '$b';
}

/// Rupiah lengkap: 589000 → "Rp589.000".
String rp(int n) => 'Rp${groupThousands(n)}';

/// Nomor WA untuk wa.me: hanya angka, awalan 0 jadi 62.
String waNumber(String raw) {
  var d = raw.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('0')) d = '62${d.substring(1)}';
  return d;
}

/// Tampilan nomor: "081234567890" → "0812 3456 7890". Selain itu apa adanya.
String formatPhone(String raw) {
  final t = raw.trim();
  if (!RegExp(r'^\d{9,}$').hasMatch(t)) return t;
  final b = StringBuffer();
  for (var i = 0; i < t.length; i++) {
    if (i > 0 && i % 4 == 0) b.write(' ');
    b.write(t[i]);
  }
  return '$b';
}
