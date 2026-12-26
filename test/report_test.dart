import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/app/app.dart';
import 'package:jastip_app/features/orders/order.dart';
import 'package:jastip_app/features/report/report_data.dart';
import 'package:jastip_app/features/report/today_data.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';
import 'test_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  test('Angka laporan: fee, belanja, untung bersih, refund, per brand', () {
    const e = 'e1';
    final orders = [
      const Order(
        eventId: e,
        name: 'A',
        brand: 'Azane',
        size: 'M',
        customer: 'X',
        status: OrderStatus.dibeli,
        price: 500000,
        fee: 30000,
        paid: true,
      ),
      const Order(
        eventId: e,
        name: 'B',
        brand: 'Azane',
        size: 'M',
        customer: 'Y',
        status: OrderStatus.dibeli,
        price: 300000,
        fee: 20000,
        paid: true,
      ),
      const Order(
        eventId: e,
        name: 'C',
        brand: 'Huwaida',
        size: 'L',
        customer: 'Z',
        status: OrderStatus.dibeli,
        price: 200000,
        fee: 15000,
        paid: true,
      ),
      const Order(
        eventId: e,
        name: 'D',
        brand: 'Huwaida',
        size: 'L',
        customer: 'W',
        status: OrderStatus.kosong,
        price: 100000,
        fee: 10000,
        paid: true,
      ),
      const Order(
        eventId: e,
        name: 'E',
        brand: 'Huwaida',
        size: 'L',
        customer: 'V',
        status: OrderStatus.kosong,
        price: 100000,
        fee: 10000,
      ),
    ];
    final r = EventReport(orders, const [
      EventCost(eventId: e, label: 'Tiket', amount: 25000),
      EventCost(eventId: e, label: 'Parkir', amount: 10000),
    ]);
    expect(r.fee, 65000);
    expect(r.spend, 1000000);
    expect(r.costTotal, 35000);
    expect(r.net, 30000);
    expect(r.refunds.map((o) => o.name), ['D']);
    expect(r.brands.first.brand, 'Azane');
    expect(r.brands.first.fee, 50000);
  });

  testWidgets('Laporan: biaya event tambah/hapus dan untung bersih', (t) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final repo = await sampleRepository();
    await t.pumpWidget(
      JastipApp(repository: repo, now: () => DateTime(2026, 11, 28)),
    );
    await t.pump();
    await t.tap(find.text('Bazaar Raya Collections').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Laporan'));
    await t.pumpAndSettle();
    await t.tap(find.text('Hasil'));
    await t.pumpAndSettle();
    expect(find.text('Untung bersih'), findsOneWidget);
    expect(find.text('Rp80.000'), findsWidgets); // fee jastip

    await t.tap(find.text('Biaya event ›'));
    await t.pumpAndSettle();
    await t.tap(find.text('+ Parkir 10rb'));
    await t.pumpAndSettle();
    expect(repo.costsOf('e1').single.amount, 10000);
    await t.tap(find.bySemanticsLabel('Hapus Parkir'));
    await t.pumpAndSettle();

    await t.tap(find.text('Biaya lain'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Tiket');
    await t.enterText(find.byType(TextField).last, '25000');
    await t.tap(find.text('Tambah biaya'));
    await t.pumpAndSettle();
    expect(repo.costsOf('e1').single.label, 'Tiket');
    expect(repo.costsOf('e1').single.amount, 25000);

    await t.tap(find.bySemanticsLabel('Hapus Tiket'));
    await t.pumpAndSettle();
    expect(repo.costsOf('e1'), isEmpty);
  });

  testWidgets('Laporan: refund Beres', (t) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final repo = await sampleRepository();
    final o = repo
        .ordersOf('e1')
        .firstWhere((o) => o.status == OrderStatus.baru);
    await repo.saveOrder(
      o
          .copyWith(paid: true, price: 100000, fee: 10000)
          .withStatus(OrderStatus.kosong),
    );
    await t.pumpWidget(
      JastipApp(repository: repo, now: () => DateTime(2026, 11, 28)),
    );
    await t.pump();
    await t.tap(find.text('Bazaar Raya Collections').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Laporan'));
    await t.pumpAndSettle();
    await t.tap(find.text('Hasil'));
    await t.pumpAndSettle();
    final before = repo.ordersOf('e1').where((o) => o.needsRefund).length;
    expect(before, greaterThan(0));
    expect(find.textContaining('perlu diberesin'), findsOneWidget);
    await t.tap(find.text('Lihat'));
    await t.pumpAndSettle();
    await t.tap(find.text('Beres').first);
    await t.pumpAndSettle();
    expect(repo.ordersOf('e1').where((o) => o.needsRefund).length, before - 1);
    expect(repo.ordersOf('e1').where((o) => o.refunded), isNotEmpty);
  });

  test(
    'Angka Hari ini: uang titipan, siap dibeli, belum transfer, berhasil',
    () {
      Order o(
        String brand,
        String who,
        OrderStatus st, {
        int price = 100000,
        int fee = 10000,
        bool paid = false,
        bool sent = false,
        bool refunded = false,
      }) => Order(
        name: 'x',
        brand: brand,
        size: 'M',
        customer: who,
        customerId: who,
        status: st,
        price: price,
        fee: fee,
        paid: paid,
        refunded: refunded,
        infoSentAt: sent ? DateTime(2026) : null,
      );
      final r = TodayReport([
        o('A', 'p1', OrderStatus.tersedia, paid: true),
        o('A', 'p1', OrderStatus.baru, paid: true, price: 200000, fee: 20000),
        o('B', 'p2', OrderStatus.baru, paid: true),
        o('A', 'p3', OrderStatus.kosong, paid: true), // refund 110.000
        o('A', 'p3', OrderStatus.batal, paid: true, refunded: true),
        o('A', 'p4', OrderStatus.baru, sent: true),
        o('A', 'p4', OrderStatus.baru, price: 0, fee: 0),
        o('B', 'p5', OrderStatus.tersedia),
        o('A', 'p6', OrderStatus.dibeli, paid: true),
        o('A', 'p6', OrderStatus.kosong),
      ]);
      expect(r.readyCount, 3);
      expect(r.readySpend, 400000);
      expect(r.heldFee, 40000);
      expect(r.refund, 110000);
      expect(r.refundCount, 1);
      expect(r.held, 550000);
      expect(r.readyBrands.first.brand, 'A');
      expect(r.unpaidItems, 3);
      expect(r.unpaidTotal, 220000);
      final p4 = r.unpaidCustomers.firstWhere((c) => c.name == 'p4');
      expect(p4.noPrice, 1);
      expect(p4.billed, isTrue);
      expect(
        r.unpaidCustomers.firstWhere((c) => c.name == 'p5').billed,
        isFalse,
      );
      expect(r.bought, 1);
      expect(r.kosong, 2);
      expect(r.batal, 1);
      expect(r.decided, 4);
      expect(r.successPercent, 25);
      expect(r.lostFee, 30000);
      expect(r.running, 6);
      expect(TodayReport(const []).successPercent, isNull);
    },
  );

  testWidgets('Laporan: Hari ini jadi layar awal dan tombolnya jalan', (
    t,
  ) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final repo = await sampleRepository();
    await t.pumpWidget(
      JastipApp(repository: repo, now: () => DateTime(2026, 11, 28)),
    );
    await t.pump();
    await t.tap(find.text('Bazaar Raya Collections').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Laporan'));
    await t.pumpAndSettle();
    expect(find.text('UANG TITIPAN YANG KAMU PEGANG'), findsOneWidget);
    expect(find.text('Untung bersih'), findsNothing);
    await t.tap(find.text('Hasil'));
    await t.pumpAndSettle();
    expect(find.text('Untung bersih'), findsOneWidget);
    await t.tap(find.text('Hari ini'));
    await t.pumpAndSettle();
    expect(find.text('Untung bersih'), findsNothing);
  });
}
