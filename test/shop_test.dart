import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/app/app.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/features/orders/order.dart';
import 'package:jastip_app/widgets/press_scale.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'sample_data.dart';
import 'test_fonts.dart';

int _id = 0;
Order _ada(
  String name,
  String customer, {
  int price = 100000,
  int fee = 20000,
}) => Order(
  id: 'o${++_id}',
  eventId: 'e1',
  name: name,
  brand: 'Azane',
  size: 'M',
  variant: 'Hitam',
  customer: customer,
  // Satu nomor = satu pelanggan, jadi tiap nama diberi nomor sendiri.
  wa: customer == 'Dewi' ? '081111111111' : '081234567890',
  price: price,
  fee: fee,
  status: OrderStatus.tersedia,
);

Future<JastipRepository> _repo(List<Order> orders) async {
  final repo = JastipRepository(
    MemoryStore(events: sampleEvents, orders: orders),
  );
  await repo.load();
  return repo;
}

Future<void> _openShop(
  WidgetTester t,
  JastipRepository repo, {
  Future<bool> Function(Uri, {LaunchMode mode})? launcher,
  bool showUnpaid = true,
}) async {
  t.view.physicalSize = const Size(780, 3200);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    JastipApp(
      repository: repo,
      now: () => DateTime(2026, 11, 28),
      launcher:
          launcher ?? (u, {mode = LaunchMode.platformDefault}) async => true,
    ),
  );
  await t.pump();
  await t.tap(find.text('Bazaar Raya Collections').first);
  await t.pumpAndSettle();
  await t.tap(find.text('Belanja'));
  await t.pumpAndSettle();
  // Barang yang belum transfer disembunyikan; tampilkan lewat toggle.
  final toggle = find.textContaining('Tampilkan belum transfer');
  if (showUnpaid && toggle.evaluate().isNotEmpty) {
    await t.tap(toggle);
    await t.pumpAndSettle();
  }
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Tahap Ada: Sudah transfer, lalu Sudah dibeli, lalu Selesai', (
    t,
  ) async {
    final repo = await _repo([
      _ada('Abaya A', 'Siti'),
      _ada('Abaya B', 'Dewi'),
    ]);
    await _openShop(t, repo);
    final a = repo.allOrders.first;

    // Belum transfer: tombol utama Sudah transfer, belum ada Sudah dibeli.
    expect(find.text('Sudah dibeli'), findsNothing);
    expect(find.text('Belum transfer'), findsNWidgets(2));
    await t.tap(find.text('Sudah transfer').first);
    await t.pumpAndSettle();
    expect(repo.orderById(a.id)!.paid, isTrue);
    expect(find.text('Sudah dibeli'), findsOneWidget);

    await t.tap(find.text('Sudah dibeli'));
    await t.pumpAndSettle();
    expect(repo.orderById(a.id)!.status, OrderStatus.dibeli);

    // Centang Selesai menyembunyikan barang, bisa ditampilkan lagi.
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is PressScale && w.semanticLabel == 'Centang selesai',
      ),
    );
    await t.pumpAndSettle();
    expect(repo.orderById(a.id)!.hidden, isTrue);
    expect(find.text('Abaya A'), findsNothing);
    expect(find.text('Tampilkan 1 barang yang sudah beres'), findsOneWidget);
    await t.tap(find.text('Tampilkan 1 barang yang sudah beres'));
    await t.pumpAndSettle();
    expect(find.text('Abaya A'), findsOneWidget);
    expect(find.text('Sembunyikan lagi yang sudah beres'), findsOneWidget);

    // Urungkan membuka lagi dan kembali ke Ada (sudah transfer).
    await t.tap(find.text('Urungkan').first);
    await t.pumpAndSettle();
    final back = repo.orderById(a.id)!;
    expect(back.status, OrderStatus.tersedia);
    expect(back.hidden, isFalse);
    expect(back.paid, isTrue);
  });

  testWidgets('Harga kosong: Isi harga dulu menyimpan harga, tetap Ada', (
    t,
  ) async {
    final repo = await _repo([_ada('Abaya C', 'Siti', price: 0, fee: 0)]);
    await _openShop(t, repo);
    expect(find.text('Sudah transfer'), findsNothing);
    await t.tap(find.text('Isi harga dulu'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(0), '300000');
    await t.enterText(find.byType(TextField).at(1), '30000');
    await t.tap(find.text('Simpan harga'));
    await t.pumpAndSettle();
    final o = repo.allOrders.single;
    expect(o.price, 300000);
    expect(o.fee, 30000);
    expect(o.status, OrderStatus.tersedia);
    expect(find.text('Sudah transfer'), findsOneWidget);
  });

  testWidgets('Ikon WA: satu pesan untuk beberapa barang satu pelanggan', (
    t,
  ) async {
    final repo = await _repo([
      _ada('Abaya A', 'Siti'),
      _ada('Abaya B', 'Siti', price: 200000, fee: 30000),
      _ada('Abaya D', 'Dewi'),
    ]);
    await repo.addAccount(
      const BankAccount(bank: 'BCA', number: '1234567890', holder: 'Ananda'),
    );
    final launched = <Uri>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async => null,
    );
    await _openShop(
      t,
      repo,
      launcher: (u, {mode = LaunchMode.platformDefault}) async {
        launched.add(u);
        return true;
      },
    );
    final wa = find.byWidgetPredicate(
      (w) => w is PressScale && w.semanticLabel == 'Kirim info ke WhatsApp',
    );
    await t.tap(wa.first); // Abaya A (Siti)
    await t.pumpAndSettle();
    expect(find.text('Tagih Siti'), findsOneWidget);
    // Semua barang yang belum transfer terpilih dari awal.
    expect(find.text('Total yang ditransfer (2 barang)'), findsOneWidget);
    await t.tap(find.text('Abaya B').last);
    await t.pumpAndSettle();
    expect(find.text('Total yang ditransfer (1 barang)'), findsOneWidget);
    await t.tap(find.text('Abaya B').last);
    await t.pumpAndSettle();
    // Barang pelanggan lain tidak ikut (yang di latar cuma satu, kartu belanja).
    expect(find.text('Abaya D'), findsOneWidget);

    await t.ensureVisible(find.text('Kirim WA'));
    await t.pumpAndSettle();
    await t.tap(find.text('Kirim WA'));
    await t.pumpAndSettle();
    final text = launched.single.queryParameters['text']!;
    expect(text, contains('TOTAL TRANSFER'));
    expect(text, isNot(contains('Siti')));
    expect(text, contains('1. Abaya A'));
    expect(text, contains('2. Abaya B'));
    expect(text, contains('BCA 1234567890'));
    expect(
      repo.allOrders
          .where((o) => o.customer == 'Siti')
          .every((o) => o.infoSentAt != null),
      isTrue,
    );
    expect(
      repo.allOrders.firstWhere((o) => o.customer == 'Dewi').infoSentAt,
      isNull,
    );
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  test('Dibeli tidak bisa dicapai tanpa transfer', () async {
    final repo = await _repo([_ada('Abaya A', 'Siti')]);
    final o = repo.allOrders.single;
    await expectLater(
      repo.saveOrder(o.withStatus(OrderStatus.dibeli)),
      throwsArgumentError,
    );
    await repo.saveOrder(o.copyWith(paid: true).withStatus(OrderStatus.dibeli));
    expect(repo.allOrders.single.status, OrderStatus.dibeli);
  });
}
