import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/app/app.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/features/orders/customer_groups.dart';
import 'package:jastip_app/features/orders/format.dart';
import 'package:jastip_app/features/orders/order.dart';
import 'package:jastip_app/features/orders/order_list_screen.dart';
import 'package:jastip_app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'test_app.dart';
import 'test_fonts.dart';

Future<void> _phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Future<void> _pumpList(
  WidgetTester tester,
  JastipRepository repo, {
  List<Uri>? launched,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: OrderListScreen(
        repository: repo,
        event: repo.events.first,
        launcher: (uri, {mode = LaunchMode.platformDefault}) async {
          launched?.add(uri);
          return true;
        },
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Buka bazaar dari daftar lalu filter status', (tester) async {
    await _phone(tester);
    await tester.pumpWidget(
      JastipApp(
        repository: await sampleRepository(),
        now: () => DateTime(2026, 11, 28),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Bazaar Raya Collections'));
    await tester.pumpAndSettle();

    expect(find.text('27–29 Nov · 10 titipan · 4 pelanggan'), findsOneWidget);
    expect(find.text('Abaya Premium Crinkle'), findsOneWidget);
    // Label "Belum bayar" sudah dihapus (pelanggan selalu bayar dulu).
    expect(find.textContaining('BELUM BAYAR'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Kosong'),
      100,
      scrollable: find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kosong'));
    await tester.pump();
    expect(find.text('Pashmina Silk Premium'), findsOneWidget);
    expect(find.text('Abaya Premium Crinkle'), findsNothing);

    // Tombol kembali ke daftar bazaar.
    await tester.tap(find.bySemanticsLabel('Kembali ke daftar bazaar'));
    await tester.pumpAndSettle();
    expect(find.text('Total fee'), findsOneWidget);
  });

  testWidgets('Ubah status lewat detail lalu Urungkan', (tester) async {
    await _phone(tester);
    final repo = await sampleRepository();
    await _pumpList(tester, repo);

    // Gamis Umroh Syari (id 3) mulai dari Belum dicek.
    await tester.tap(find.text('Per barang'));
    await tester.pump();
    await tester.tap(find.text('Gamis Umroh Syari'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Barang ada di booth'));
    await tester.pumpAndSettle();
    expect(repo.orderById('3')!.status, OrderStatus.tersedia);
    expect(find.text('Gamis Umroh Syari: Ada'), findsOneWidget);

    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(repo.orderById('3')!.status, OrderStatus.baru);
  });

  testWidgets('Dibeli tanpa harga membuka Isi harga dulu dengan validasi', (
    tester,
  ) async {
    await _phone(tester);
    final repo = await sampleRepository();
    // Dibeli hanya sah setelah transfer.
    await repo.saveOrder(repo.orderById('3')!.copyWith(paid: true));
    await _pumpList(tester, repo);

    await tester.tap(find.text('Per barang'));
    await tester.pump();
    await tester.tap(find.text('Gamis Umroh Syari'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sudah dibayar ke booth'));
    await tester.pumpAndSettle();

    expect(find.text('Isi harga dulu'), findsOneWidget);
    expect(repo.orderById('3')!.status, OrderStatus.baru);

    // Kosong: ditolak dengan pesan per kolom.
    await tester.tap(find.text('Tandai Dibeli'));
    await tester.pump();
    expect(find.text('Isi harganya dulu'), findsOneWidget);
    expect(find.text('Isi fee-nya dulu'), findsOneWidget);
    expect(repo.orderById('3')!.status, OrderStatus.baru);

    // Harga saja belum cukup.
    await tester.enterText(find.byType(TextField).first, '425000');
    await tester.tap(find.text('Tandai Dibeli'));
    await tester.pump();
    expect(find.text('Isi harganya dulu'), findsNothing);
    expect(find.text('Isi fee-nya dulu'), findsOneWidget);

    // Fee dari chip 30rb, lalu dua-duanya terisi.
    await tester.tap(find.text('30rb'));
    await tester.pump();
    expect(find.text('Rp455.000'), findsOneWidget);
    await tester.tap(find.text('Tandai Dibeli'));
    await tester.pumpAndSettle();

    final o = repo.orderById('3')!;
    expect(o.status, OrderStatus.dibeli);
    expect(o.price, 425000);
    expect(o.fee, 30000);
    expect(o.paid, isTrue);
  });

  testWidgets('Chat WA membuka wa.me, hapus bisa diurungkan', (tester) async {
    await _phone(tester);
    final repo = await sampleRepository();
    final launched = <Uri>[];
    await _pumpList(tester, repo, launched: launched);

    await tester.tap(find.text('Abaya Premium Crinkle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chat WA'));
    await tester.pump();
    expect(launched.single.toString(), 'https://wa.me/6281234567890');

    await tester.tap(find.bySemanticsLabel('Hapus titipan'));
    await tester.pumpAndSettle();
    expect(repo.orderById('1'), isNull);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(repo.orderById('1'), isNotNull);
  });

  testWidgets('Per pelanggan: kelompok, total, filter, tutup, chat, detail', (
    tester,
  ) async {
    await _phone(tester);
    tester.view.physicalSize = const Size(780, 3000);
    final repo = await sampleRepository();
    final launched = <Uri>[];
    await _pumpList(tester, repo, launched: launched);
    await tester.tap(find.text('Per pelanggan'));
    await tester.pump();

    // Nadia dan Rara: 1 dari 3 dibeli. Total Nadia = harga + fee.
    expect(find.text('Dimas Arya'), findsOneWidget);
    expect(find.text('2 barang, belum ada yang dibeli'), findsWidgets);
    expect(find.text('Nadia Putri'), findsOneWidget);
    expect(find.text('1 dari 3 barang dibeli'), findsNWidgets(2));
    expect(find.text('629rb'), findsOneWidget);

    // Tutup kartu Nadia, lalu buka lagi.
    await tester.tap(find.text('Nadia Putri'));
    await tester.pumpAndSettle();
    expect(find.text('Abaya Premium Crinkle'), findsNothing);
    expect(find.text('629rb'), findsOneWidget);
    await tester.tap(find.text('Nadia Putri'));
    await tester.pumpAndSettle();

    // Filter Dibeli: hanya pelanggan yang punya barang Dibeli.
    await tester.tap(find.text('Dibeli'));
    await tester.pump();
    expect(find.text('Dimas Arya'), findsNothing);
    expect(find.text('Abaya Premium Crinkle'), findsOneWidget);
    expect(find.text('French Khimar Ceruty'), findsNothing);
    expect(find.text('1 dari 3 barang dibeli'), findsNWidgets(2));
    expect(find.text('Harga 589rb + fee 40rb'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Chat WA Nadia Putri'));
    await tester.pump();
    expect(launched.single.toString(), 'https://wa.me/6281234567890');

    // Ketuk barang membuka lembar detail yang sama.
    await tester.tap(find.text('Abaya Premium Crinkle'));
    await tester.pumpAndSettle();
    expect(find.text('Barang ada di booth'), findsOneWidget);
  });

  test('Dua pelanggan bernama sama tetap terpisah, Dibeli lebih dulu', () {
    const a = Order(
      id: '1',
      eventId: 'e',
      name: 'A',
      brand: '',
      size: '',
      customer: 'Nadia',
      customerId: 'c1',
    );
    final groups = groupByCustomer([
      a,
      a.copyWith(id: '2', status: OrderStatus.dibeli),
      a.copyWith(id: '3', customerId: 'c2'),
    ]);
    expect([for (final g in groups) g.id], ['c1', 'c2']);
    expect([for (final o in groups.first.shown) o.id], ['2', '1']);
  });

  test('rkTotal', () {
    expect(rkTotal(808000), '808rb');
    expect(rkTotal(999600), '1jt');
    expect(rkTotal(1090000), '1,09jt');
    expect(rkTotal(1500000), '1,5jt');
    expect(rkTotal(10000000), '10jt');
  });

  testWidgets(
    'Tagih muncul untuk data lama; barang tanpa harga diberi petunjuk',
    (tester) async {
      await _phone(tester);
      final repo = await sampleRepository();
      final base = repo.allOrders.first;
      // Pelanggan baru: satu barang lengkap, satu barang belum ada fee (data lama).
      await repo.saveOrder(
        base.copyWith(
          id: '',
          customer: 'Lama Sekali',
          customerId: '',
          wa: '081200000001',
          price: 300000,
          fee: 30000,
          status: OrderStatus.baru,
          paid: false,
          refunded: false,
          infoSentAt: null,
        ),
      );
      await repo.saveOrder(
        base.copyWith(
          id: '',
          customer: 'Lama Sekali',
          customerId: '',
          wa: '081200000001',
          price: 250000,
          fee: 0,
          status: OrderStatus.tersedia,
          paid: false,
          refunded: false,
          infoSentAt: null,
        ),
      );
      await _pumpList(tester, repo);
      expect(find.text('Tagih Rp330.000'), findsOneWidget);
      expect(
        find.textContaining('1 barang belum ada harga atau fee'),
        findsOneWidget,
      );
    },
  );
}
