import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/features/orders/customer_groups.dart';
import 'package:jastip_app/features/orders/order.dart';
import 'package:jastip_app/features/payment/payment_message.dart';

import 'sample_data.dart';

Order _o(String id, String brand, {OrderStatus s = OrderStatus.baru}) => Order(
  id: id,
  eventId: 'e',
  name: 'Abaya Daily Basic $id',
  brand: brand,
  variant: 'Hitam',
  size: 'M',
  customer: 'Siti',
  customerId: 'c1',
  price: 450000,
  fee: 40000,
  status: s,
);

void main() {
  const acc = BankAccount(
    bank: 'BCA',
    number: '123 456 7890',
    holder: 'Nama Anda',
  );

  test('Belum dicek boleh ditagih, yang sudah transfer tidak', () {
    expect(_o('1', 'A').billable, isTrue);
    expect(_o('1', 'A', s: OrderStatus.tersedia).billable, isTrue);
    expect(_o('1', 'A').copyWith(paid: true).billable, isFalse);
    expect(_o('1', 'A', s: OrderStatus.kosong).billable, isFalse);
    expect(_o('1', 'A').copyWith(price: 0).billable, isFalse);
  });

  test('Struk: tanpa sapaan dan nama pelanggan, lebar 32, ada total', () {
    final text = buildReceiptMessage(
      orders: [_o('1', 'Huwaida Atelier'), _o('2', 'Huwaida Atelier')],
      date: DateTime(2026, 12, 23),
      title: 'Titipan Abaya',
      account: acc,
    );
    expect(text, startsWith('```'));
    expect(text, contains('TITIPAN ABAYA'));
    expect(text, contains('23 Des 2026'));
    expect(text, contains('TOTAL TRANSFER         Rp980.000'));
    expect(text, isNot(contains('Halo')));
    expect(text, isNot(contains('Siti')));
    expect(
      text,
      contains('```\n\nTransfer ke:\nBCA 123 456 7890\na.n. Nama Anda'),
    );
    for (final l in text.replaceAll('```', '').split('\n')) {
      if (l.startsWith('Transfer') ||
          l.startsWith('BCA') ||
          l.startsWith('a.n.')) {
        continue;
      }
      expect(l.length <= 32, isTrue, reason: l);
    }
  });

  test('Fleksibel: tebal dan miring WhatsApp, tanpa sapaan', () {
    final text = buildReceiptMessage(
      orders: [_o('1', 'Huwaida Atelier')],
      date: DateTime(2026, 12, 23),
      title: 'Jastip *Nan*',
      account: acc,
      style: ReceiptStyle.fleksibel,
    );
    expect(text, contains('*JASTIP NAN*'));
    expect(text, contains('_23 Des 2026_'));
    expect(text, contains('*Rp490.000*'));
    expect(text, contains('*BCA 123 456 7890*'));
    expect(text, isNot(contains('Halo')));
  });

  test('Refund memakai harga + fee', () {
    final text = buildRefundMessage(
      customer: 'Siti Aminah',
      orders: [_o('1', 'A', s: OrderStatus.kosong)],
    );
    expect(text, contains('Rp490.000'));
  });

  test('Per brand: urut A-Z, tanpa brand di akhir grup sendiri', () {
    final g = groupByBrand([_o('1', 'Zahra'), _o('2', 'Huwaida'), _o('3', '')]);
    expect(g.map((e) => e.name), ['Huwaida', 'Tanpa brand', 'Zahra']);
  });

  test('Sudah transfer satu pelanggan sekali ketuk, bisa diurungkan', () async {
    final repo = JastipRepository(
      MemoryStore(events: sampleEvents, orders: [_o('1', 'A'), _o('2', 'B')]),
    );
    await repo.load();
    await repo.setPaid(['1', '2'], true);
    expect(repo.allOrders.every((o) => o.paid), isTrue);
    await repo.setPaid(['1', '2'], false);
    expect(repo.allOrders.any((o) => o.paid), isFalse);
  });
}
