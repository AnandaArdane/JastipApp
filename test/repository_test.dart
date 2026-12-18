import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/features/orders/order.dart';

import 'sample_data.dart';

void main() {
  late JastipRepository repo;

  setUp(() async {
    repo = JastipRepository(
      MemoryStore(events: sampleEvents, orders: sampleOrders),
    );
    await repo.load();
  });

  test('memuat pesanan per event', () {
    expect(repo.events.single.id, 'e1');
    expect(repo.ordersOf('e1'), hasLength(10));
    expect(repo.ordersOf('zzz'), isEmpty);
  });

  test('simpan pesanan baru dapat id dan memberi tahu pendengar', () async {
    var notified = 0;
    repo.addListener(() => notified++);
    final saved = await repo.saveOrder(
      const Order(
        eventId: 'e1',
        name: 'Abaya Baru',
        brand: 'Azane',
        size: 'M',
        customer: 'Sari',
      ),
    );
    expect(saved.id, isNotEmpty);
    expect(repo.ordersOf('e1'), hasLength(11));
    expect(notified, 1);
  });

  test('ubah status dan hapus', () async {
    await repo.setStatus('3', OrderStatus.tersedia);
    expect(repo.orderById('3')!.status, OrderStatus.tersedia);
    await repo.deleteOrder('3');
    expect(repo.orderById('3'), isNull);
  });

  test('Dibeli ditolak sebelum transfer, sah sesudahnya', () async {
    expect(repo.orderById('3')!.paid, isFalse);
    await expectLater(
      repo.setStatus('3', OrderStatus.dibeli),
      throwsArgumentError,
    );
    expect(repo.orderById('3')!.status, isNot(OrderStatus.dibeli));
    await repo.saveOrder(repo.orderById('3')!.copyWith(paid: true));
    await repo.setStatus('3', OrderStatus.dibeli);
    expect(repo.orderById('3')!.status, OrderStatus.dibeli);
  });

  test('data lama: Dibeli tanpa transfer dirapikan saat dimuat', () async {
    final legacy = JastipRepository(
      MemoryStore(
        events: sampleEvents,
        orders: const [
          Order(
            id: '1',
            eventId: 'e1',
            name: 'x',
            brand: 'b',
            size: 'M',
            customer: 'c',
            status: OrderStatus.dibeli,
          ),
        ],
      ),
    );
    await legacy.load();
    expect(legacy.orderById('1')!.paid, isTrue);
  });

  test('tahap pembayaran: belum, menunggu, sudah transfer', () {
    const o = Order(
      name: 'x',
      brand: 'b',
      size: 'M',
      customer: 'c',
      status: OrderStatus.tersedia,
    );
    expect(o.payStage, PayStage.none);
    expect(o.infoUnsent, isTrue);
    final sent = o.copyWith(infoSentAt: DateTime(2026, 11, 28));
    expect(sent.payStage, PayStage.waiting);
    expect(sent.awaitingPayment, isTrue);
    final paid = o.copyWith(paid: true);
    expect(paid.payStage, PayStage.paid);
    expect(paid.infoUnsent, isFalse);
  });

  test('Dibeli butuh harga dan fee dua-duanya', () {
    const o = Order(
      name: 'x',
      brand: 'b',
      size: 'M',
      customer: 'c',
      price: 100000,
    );
    expect(o.needsPrice, isTrue);
    expect(o.copyWith(fee: 20000).needsPrice, isFalse);
  });

  test('hapus event ikut menghapus pesanannya', () async {
    await repo.deleteEvent('e1');
    expect(repo.events, isEmpty);
    expect(repo.ordersOf('e1'), isEmpty);
  });

  test('rentang tanggal event', () {
    expect(sampleEvents.first.dateRange, '27–29 Nov');
    expect(
      JastipEvent(
        id: 'x',
        name: 'x',
        start: DateTime(2026, 11, 30),
        endDate: DateTime(2026, 12, 2),
      ).dateRange,
      '30 Nov – 2 Des',
    );
  });
}
