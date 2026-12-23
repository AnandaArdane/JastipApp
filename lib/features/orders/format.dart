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

/// Seperti [rk], tapi jutaan sampai dua desimal, untuk total: 1095000 →
/// "1,1jt", 1090000 → "1,09jt".
String rkTotal(int n) {
  if (n < 999500) return rk(n);
  final t = (n / 1000000).toStringAsFixed(2);
  return '${t.replaceFirst(RegExp(r'\.?0+$'), '').replaceAll('.', ',')}jt';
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

/// Nomor WA bentuk seragam (untuk wa.me dan pencocokan pelanggan): hanya
/// angka, awalan 0 atau 8 jadi 62, "620..." jadi "62...".
/// "0812-3456-7890", "+62 812 3456 7890" dan "62812..." semuanya menjadi
/// "6281234567890". Kosong kalau tidak ada angka.
String waNumber(String raw) {
  var d = raw.replaceAll(RegExp(r'\D'), '');
  if (d.isEmpty) return '';
  if (d.startsWith('0062')) d = d.substring(2);
  if (d.startsWith('620')) d = '62${d.substring(3)}';
  if (d.startsWith('0')) d = '62${d.substring(1)}';
  if (d.startsWith('8')) d = '62$d';
  return d;
}

/// Nama dirapikan: spasi di awal, akhir, dan ganda dibuang.
String cleanName(String raw) => raw.trim().replaceAll(RegExp(r'\s+'), ' ');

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
