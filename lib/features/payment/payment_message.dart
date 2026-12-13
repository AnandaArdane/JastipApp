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

/// Satu pesan WA untuk beberapa barang satu pelanggan (papan C4).
String buildGroupPaymentMessage({
  required String customer,
  required List<Order> orders,
  BankAccount? account,
  String note = '',
}) {
  final first = customer.trim().split(RegExp(r'\s+')).first;
  final total = orders.fold<int>(0, (s, o) => s + o.price + o.fee);
  final lines = <String>[
    'Halo kak $first, ${orders.length > 1 ? 'titipan kakak yang ADA ✨' : 'titipan kakak ADA ✨'}',
    '',
  ];
  for (var i = 0; i < orders.length; i++) {
    final o = orders[i];
    final detail = [
      o.brand,
      o.variant,
      o.size,
    ].where((s) => s.trim().isNotEmpty).join(', ');
    lines
      ..add('${i + 1}. ${o.name} ($detail)')
      ..add(
        '   Harga ${rp(o.price)} + fee ${rp(o.fee)} = ${rp(o.price + o.fee)}',
      );
  }
  lines
    ..add('')
    ..add('Total transfer: ${rp(total)}');
  if (account != null) {
    lines
      ..add('')
      ..add('Transfer ke:')
      ..add('${account.bank} ${account.number}')
      ..add('a.n. ${account.holder}');
  }
  if (note.trim().isNotEmpty) {
    lines
      ..add('')
      ..add(note.trim());
  }
  return lines.join('\n');
}
