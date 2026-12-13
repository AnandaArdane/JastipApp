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
