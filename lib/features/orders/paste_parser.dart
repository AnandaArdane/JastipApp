/// Hasil baca chat WA: satu pelanggan dengan beberapa barang.
class PastedItem {
  PastedItem();

  String name = '';
  String brand = '';
  String size = '';
  String variant = '';
  int price = 0;
  int fee = 0;
}

class PastedGroup {
  PastedGroup();

  String customer = '';
  String wa = '';
  final List<PastedItem> items = [];
}

/// Harga seperti "589rb", "1,2jt", "Rp 159.000" jadi angka rupiah.
int parsePrice(String v) {
  final s = v
      .toLowerCase()
      .replaceAll(RegExp(r'rp\.?'), '')
      .replaceAll(RegExp(r'\s'), '');
  var m = RegExp(r'(\d+(?:[.,]\d+)?)(jt|juta)').firstMatch(s);
  if (m != null) {
    return (double.parse(m[1]!.replaceAll(',', '.')) * 1e6).round();
  }
  m = RegExp(r'(\d+(?:[.,]\d+)?)(rb|ribu|k)\b').firstMatch(s);
  if (m != null) {
    return (double.parse(m[1]!.replaceAll(',', '.')) * 1e3).round();
  }
  final d = s.replaceAll(RegExp(r'[^\d]'), '');
  return d.isEmpty ? 0 : int.parse(d);
}

String normalizeSize(String v) {
  final s = v.trim();
  final l = s.toLowerCase().replaceAll(RegExp(r'\s'), '');
  if (const ['allsize', 'freesize', 'fs', 'all', 'bebas'].contains(l)) {
    return 'All';
  }
  if (l == '2xl') {
    return 'XXL';
  }
  if (l == '3xl') {
    return 'XXXL';
  }
  if (RegExp(r'^(xxs|xs|s|m|l|xl|xxl|xxxl)$').hasMatch(l)) {
    return l.toUpperCase();
  }
  return s;
}

String _field(String rawKey) {
  final k = rawKey
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final t = k.split(' ');
  if (RegExp(r'barang|produk|item|artikel').hasMatch(k)) {
    return 'name';
  }
  if (RegExp(r'brand|tenant|toko|merk|merek|booth').hasMatch(k)) {
    return 'brand';
  }
  if (RegExp(r'ukuran|size').hasMatch(k) || k == 'uk') {
    return 'size';
  }
  if (RegExp(r'harga|price|hrg').hasMatch(k)) {
    return 'price';
  }
  if (RegExp(r'\bfee\b|jasa').hasMatch(k)) {
    return 'fee';
  }
  // Di opsi A, "Warna" jadi Variasi.
  if (RegExp(r'warna|colou?r|variasi|varian|motif').hasMatch(k)) {
    return 'variant';
  }
  if (RegExp(r'whatsapp|telp|telepon|kontak').hasMatch(k) ||
      t.any(
        (w) => const ['wa', 'hp', 'nomor', 'no', 'nohp', 'nowa'].contains(w),
      )) {
    return 'wa';
  }
  if (RegExp(r'nama|pemesan|pelanggan').hasMatch(k)) {
    return 'cust';
  }
  return '';
}

String _normWa(String v) {
  var d = v.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('62')) d = '0${d.substring(2)}';
  return d;
}

String _normBrand(String v, List<String> known) {
  final s = v.trim();
  if (s.isEmpty) {
    return '';
  }
  final l = s.toLowerCase();
  for (final b in known) {
    if (b.toLowerCase() == l) {
      return b;
    }
  }
  if (l.length >= 3) {
    for (final b in known) {
      if (b.toLowerCase().contains(l)) {
        return b;
      }
    }
  }
  return s;
}

/// Membaca balasan pelanggan berformat "Label: isi" (Nama barang, Brand,
/// Ukuran, Variasi/Warna, Harga, Fee, Nama, No WA). Mengikuti parseWA di
/// prototipe v1. [knownBrands] dipakai untuk merapikan nama brand.
List<PastedGroup> parsePastedChat(
  String text, {
  List<String> knownBrands = const [],
}) {
  final groups = <PastedGroup>[];
  PastedGroup? g;
  PastedItem? it;
  String? sender;

  void newGroup() {
    g = PastedGroup();
    groups.add(g!);
    it = null;
  }

  void newItem() {
    if (g == null) newGroup();
    it = PastedItem();
    g!.items.add(it!);
  }

  bool filled(PastedItem i, String f) => switch (f) {
    'name' => i.name.isNotEmpty,
    'brand' => i.brand.isNotEmpty,
    'size' => i.size.isNotEmpty,
    'variant' => i.variant.isNotEmpty,
    'price' => i.price > 0,
    'fee' => i.fee > 0,
    _ => false,
  };

  newGroup();
  for (final raw in text.split(RegExp(r'\r?\n'))) {
    var line = raw;
    // [05.48, 24/11/2026] Nama: ...
    final pre = RegExp(r'^\s*\[[^\]]{4,40}\]\s*([^:]{1,40}):\s*')
        .firstMatch(line);
    if (pre != null) {
      sender ??= pre[1]!.trim();
      line = line.substring(pre.end);
    }
    line = line
        .replaceAll(RegExp(r'[*_~]'), '')
        .replaceFirst(RegExp(r'^\s*(?:[-•·▪➤>]+|\d+[.)])\s*'), '')
        .trim();
    if (line.isEmpty) continue;
    if (RegExp(
      r'^(barang|item|pesanan|produk|order)\s*(ke)?\s*-?\s*\d+\s*:?\s*$',
      caseSensitive: false,
    ).hasMatch(line)) {
      newItem();
      continue;
    }
    final m = RegExp(r'^([^:=]{1,32}?)\s*[:=]\s*(.*)$').firstMatch(line);
    if (m == null) continue;
    final f = _field(m[1]!);
    final v = m[2]!.trim();
    if (f.isEmpty || v.isEmpty) continue;
    if (f == 'cust') {
      if (g!.customer.isNotEmpty) newGroup();
      g!.customer = v;
      continue;
    }
    if (f == 'wa') {
      if (g!.wa.isNotEmpty) newGroup();
      g!.wa = _normWa(v);
      continue;
    }
    if (it == null || filled(it!, f)) newItem();
    final i = it!;
    switch (f) {
      case 'name':
        i.name = v;
      case 'brand':
        i.brand = _normBrand(v, knownBrands);
      case 'size':
        i.size = normalizeSize(v);
      case 'variant':
        i.variant = v;
      case 'price':
        i.price = parsePrice(v);
      case 'fee':
        i.fee = parsePrice(v);
    }
  }

  bool hasItem(PastedItem i) =>
      i.name.isNotEmpty || i.brand.isNotEmpty || i.price > 0;
  final out = groups
      .where(
        (x) => x.items.any(hasItem) || x.customer.isNotEmpty || x.wa.isNotEmpty,
      )
      .toList();
  for (final x in out) {
    x.items.removeWhere((i) => !hasItem(i));
  }
  if (out.length == 1) {
    final x = out.first;
    final senderIsNumber =
        sender != null && RegExp(r'^\+?\d[\d\s-]+$').hasMatch(sender);
    if (x.customer.isEmpty && sender != null && !senderIsNumber) {
      x.customer = sender;
    }
    if (x.wa.isEmpty) {
      final p = RegExp(r'(?:\+?62|0)8[\d\s-]{7,15}\d').firstMatch(text);
      if (p != null) {
        x.wa = _normWa(p[0]!);
      } else if (senderIsNumber) {
        x.wa = _normWa(sender);
      }
    }
  }
  return out.where((x) => x.items.isNotEmpty).toList();
}
