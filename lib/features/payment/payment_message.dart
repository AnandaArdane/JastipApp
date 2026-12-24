import '../orders/format.dart';
import '../orders/order.dart';

/// Pesan WA permintaan transfer untuk barang yang ada (papan C1).
String buildPaymentMessage({
  required Order order,
  required int price,
  required int fee,
  BankAccount? account,
  String note = '',
}) {
  final first = order.customer.trim().split(RegExp(r'\s+')).first;
  final detail = [
    order.brand,
    order.variant,
    order.size,
  ].where((s) => s.trim().isNotEmpty).join(', ');
  return [
    'Halo kak $first, ${order.name} ($detail) ADA ✨',
    '',
    'Harga barang: ${rp(price)}',
    'Fee jastip: ${rp(fee)}',
    'Total: ${rp(price + fee)}',
    if (account != null) ...[
      '',
      'Transfer ke:',
      '${account.bank} ${account.number}',
      'a.n. ${account.holder}',
    ],
    if (note.trim().isNotEmpty) ...['', note.trim()],
  ].join('\n');
}

/// Pesan pengingat transfer.
String buildReminderMessage(Order order) {
  final first = order.customer.trim().split(RegExp(r'\s+')).first;
  return 'Halo kak $first, mengingatkan ya untuk transfer ${order.name} '
      'sebesar ${rp(order.price + order.fee)}. Kalau sudah, kirim bukti transfernya ya kak 🙏';
}

/// Gaya pesan tagihan: struk huruf berlebar sama (bawaan) atau fleksibel
/// yang mengalir di HP sempit.
enum ReceiptStyle {
  struk('Struk'),
  fleksibel('Fleksibel');

  const ReceiptStyle(this.label);
  final String label;
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// "23 Des 2026".
String receiptDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

String _detail(Order o) =>
    [o.brand, o.variant, o.size].where((s) => s.trim().isNotEmpty).join(', ');

/// Pecah teks per kata supaya tiap baris paling panjang [width].
List<String> _wrap(String text, int width) {
  final out = <String>[];
  var cur = '';
  for (final w in text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty)) {
    final next = cur.isEmpty ? w : '$cur $w';
    if (next.length > width && cur.isNotEmpty) {
      out.add(cur);
      cur = w;
    } else {
      cur = next;
    }
  }
  if (cur.isNotEmpty) out.add(cur);
  return out;
}

/// Judul struk paling panjang selebar struknya.
const receiptTitleMax = 32;

/// Rapikan judul struk: satu baris, tanpa tanda format WhatsApp yang bisa
/// merusak pesan, paling panjang [receiptTitleMax] huruf.
String cleanReceiptTitle(String title) {
  final t = title
      .replaceAll(RegExp(r'[`*_~]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return t.length <= receiptTitleMax
      ? t
      : t.substring(0, receiptTitleMax).trim();
}

/// Pesan tagihan satu pelanggan berbentuk struk, tanpa nama pelanggan dan
/// tanpa sapaan. Format yang dipakai hanya yang didukung WhatsApp: tiga
/// backtick (huruf berlebar sama), `*tebal*` dan `_miring_`.
String buildReceiptMessage({
  required List<Order> orders,
  required DateTime date,
  required String title,
  BankAccount? account,
  ReceiptStyle style = ReceiptStyle.struk,
  String? eventName,
}) {
  final total = orders.fold<int>(0, (s, o) => s + o.price + o.fee);
  final heading = cleanReceiptTitle(title).toUpperCase();
  final bank = account == null
      ? null
      : '${account.bank} ${account.number}\na.n. ${account.holder}';
  if (style == ReceiptStyle.fleksibel) {
    final line = '\u2501' * 18;
    final b = StringBuffer()..writeln(line);
    if (heading.isNotEmpty) b.writeln('*$heading*');
    b
      ..writeln('_${receiptDate(date)}_')
      ..writeln(line);
    for (var i = 0; i < orders.length; i++) {
      final o = orders[i];
      if (i > 0) b.writeln();
      b
        ..writeln('*${i + 1}. ${o.name}*')
        ..writeln('_${_detail(o).replaceAll(', ', ' \u00b7 ')}_')
        ..writeln('Harga  ${rp(o.price)}')
        ..writeln('Fee      ${rp(o.fee)}')
        ..writeln('\u279c *${rp(o.price + o.fee)}*');
    }
    b
      ..writeln(line)
      ..writeln('*TOTAL TRANSFER*')
      ..writeln('*${rp(total)}*')
      ..write(line);
    if (bank != null) {
      b
        ..writeln()
        ..writeln()
        ..writeln('Transfer ke:')
        ..write('*${account!.bank} ${account.number}*\na.n. ${account.holder}');
    }
    return b.toString();
  }

  const w = 32;
  final eq = '=' * w, dash = '-' * w;
  String pad(String l, String r) =>
      l + ' ' * (l.length + r.length >= w ? 1 : w - l.length - r.length) + r;
  String mid(String t) => ' ' * (t.length >= w ? 0 : (w - t.length) ~/ 2) + t;
  final rows = <String>[
    eq,
    if (heading.isNotEmpty) mid(heading),
    for (final l in _wrap(eventName ?? '', w)) mid(l),
    eq,
    pad('Tanggal', receiptDate(date)),
    dash,
  ];
  for (var i = 0; i < orders.length; i++) {
    final o = orders[i];
    final name = _wrap(o.name, w - 3);
    for (var j = 0; j < name.length; j++) {
      rows.add(j == 0 ? '${i + 1}. ${name[j]}' : '   ${name[j]}');
    }
    for (final l in _wrap(_detail(o), w - 3)) {
      rows.add('   $l');
    }
    rows
      ..add(pad('   Harga', rp(o.price)))
      ..add(pad('   Fee jastip', rp(o.fee)))
      ..add(pad('   Subtotal', rp(o.price + o.fee)))
      ..add(dash);
  }
  rows
    ..add(pad('TOTAL TRANSFER', rp(total)))
    ..add(eq);
  return [
    '```${rows.join('\n')}```',
    if (bank != null) 'Transfer ke:\n$bank',
  ].join('\n\n');
}

/// Pesan refund satu pelanggan: uang yang sudah ditransfer (harga + fee)
/// dikembalikan penuh untuk barang yang kosong atau batal.
String buildRefundMessage({
  required String customer,
  required List<Order> orders,
}) {
  final first = customer.trim().split(RegExp(r'\s+')).first;
  final total = orders.fold<int>(0, (s, o) => s + o.price + o.fee);
  final names = orders.map((o) => o.name).join(', ');
  final why = orders.every((o) => o.status == OrderStatus.batal)
      ? 'dibatalkan'
      : 'kosong';
  return 'Halo kak $first, mohon maaf $names $why. '
      'Uang ${rp(total)} (harga + fee) aku kembalikan ya kak. '
      'Mohon kirim nomor rekeningnya.';
}
