import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/data/contacts_source.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/features/events/event_list_screen.dart';
import 'package:jastip_app/features/orders/order.dart';
import 'package:jastip_app/features/orders/order_form_screen.dart';
import 'package:jastip_app/features/orders/order_list_screen.dart';
import 'package:jastip_app/features/payment/accounts_screen.dart';
import 'package:jastip_app/features/payment/payment_screen.dart';
import 'package:jastip_app/features/payment/send_group_screen.dart';
import 'package:jastip_app/features/payment/send_info_screen.dart';
import 'package:jastip_app/features/report/refund_screen.dart';
import 'package:jastip_app/features/report/report_screen.dart';
import 'package:jastip_app/features/shop/shop_screen.dart';
import 'package:jastip_app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'sample_data.dart';
import 'test_fonts.dart';

Order _o(
  String id, {
  String customer = 'Siti',
  String wa = '081234567890',
  int price = 100000,
  int fee = 20000,
  OrderStatus status = OrderStatus.tersedia,
  bool paid = false,
}) => Order(
  id: id,
  eventId: 'e1',
  name: 'Abaya $id',
  brand: 'Azane',
  size: 'M',
  variant: 'Hitam',
  customer: customer,
  wa: wa,
  price: price,
  fee: fee,
  status: status,
  paid: paid,
);

Future<JastipRepository> _repo(
  List<Order> orders, {
  bool account = true,
}) async {
  final repo = JastipRepository(
    MemoryStore(events: sampleEvents, orders: orders),
  );
  await repo.load();
  if (account) {
    await repo.addAccount(
      const BankAccount(bank: 'BCA', number: '1234567890', holder: 'Ananda'),
    );
  }
  return repo;
}

Future<void> _pump(
  WidgetTester t,
  Widget Function(JastipRepository, JastipEvent) screen,
  JastipRepository repo, {
  Size size = const Size(390, 1600),
  double bottom = 0,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.view.padding = FakeViewPadding(top: 24, bottom: bottom);
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(theme: buildAppTheme(), home: screen(repo, repo.events.first)),
  );
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  final launched = <Uri>[];
  Future<bool> launcher(Uri u, {LaunchMode? mode}) async {
    launched.add(u);
    return true;
  }

  setUp(launched.clear);

  Widget list(JastipRepository r, JastipEvent e) =>
      OrderListScreen(repository: r, event: e, launcher: launcher);

  testWidgets('Isi harga sebelum transfer tidak menandai Dibeli', (t) async {
    final repo = await _repo([_o('a', price: 0, fee: 0)]);
    await _pump(t, list, repo);
    await _tap(t, find.text('Isi harga 1 barang'));
    await t.enterText(find.byType(TextField).at(0), '300000');
    await t.enterText(find.byType(TextField).at(1), '30000');
    await _tap(t, find.text('Simpan harga'));
    expect(t.takeException(), isNull);
    final o = repo.allOrders.single;
    expect((o.price, o.fee), (300000, 30000));
    expect(o.status, OrderStatus.tersedia);
    await _tap(t, find.text('Urungkan'));
    expect(repo.allOrders.single.price, 0);
  });

  testWidgets('Dibeli tanpa harga: Nanti dulu, lalu lanjut dari banner', (
    t,
  ) async {
    final repo = await _repo([_o('a', price: 0, fee: 0, paid: true)]);
    await _pump(t, list, repo);
    await _tap(t, find.text('Abaya a'));
    await _tap(t, find.text('Sudah dibayar ke booth'));
    await _tap(t, find.text('Nanti dulu'));
    expect(repo.allOrders.single.status, OrderStatus.tersedia);
    await _tap(t, find.textContaining('Isi dulu untuk Dibeli'));
    await t.enterText(find.byType(TextField).at(0), '300000');
    await t.enterText(find.byType(TextField).at(1), '30000');
    await _tap(t, find.text('Tandai Dibeli'));
    expect(repo.allOrders.single.status, OrderStatus.dibeli);
    expect(repo.allOrders.single.fee, 30000);
  });

  testWidgets('Refund: satu ketukan, tercatat, lalu bisa diurungkan', (
    t,
  ) async {
    final repo = await _repo([
      _o('a', status: OrderStatus.kosong, paid: true),
      _o('b', status: OrderStatus.batal, paid: true),
    ]);
    await _pump(t, list, repo);
    await _tap(t, find.textContaining('Kirim refund').first);
    expect(find.text('Refund'), findsWidgets);
    expect(find.text('Rp240.000'), findsWidgets);
    await _tap(t, find.text('Sudah transfer balik'));
    expect(repo.allOrders.every((o) => o.refunded), isTrue);
    expect(find.text('Semua refund sudah beres'), findsOneWidget);
    await _tap(t, find.text('Urungkan').last);
    expect(repo.allOrders.any((o) => o.refunded), isFalse);
  });

  testWidgets('Tagih: dua pelanggan bernama sama tidak tercampur', (t) async {
    final repo = await _repo([_o('a'), _o('b', wa: '089999999999')]);
    await _pump(t, list, repo);
    await _tap(t, find.text('Tagih Rp120.000').first);
    expect(find.text('Total yang ditransfer (1 barang)'), findsOneWidget);
  });

  testWidgets('Tagih: tanpa nomor WA tidak terkirim, Batal menutup', (t) async {
    final repo = await _repo([_o('a', wa: '')], account: false);
    await _pump(t, list, repo);
    await _tap(t, find.text('Tagih Rp120.000'));
    expect(find.text('Tambah rekening dulu'), findsOneWidget);
    await _tap(t, find.text('Kirim WA'));
    expect(launched, isEmpty);
    expect(repo.allOrders.single.infoSentAt, isNull);
    await _tap(t, find.text('Batal').last);
    expect(find.text('Tagih Siti'), findsNothing);
  });

  final screens = <String, Widget Function(JastipRepository, JastipEvent)>{
    'Bazaar': (r, e) =>
        EventListScreen(repository: r, now: () => DateTime(2026, 11, 28)),
    'Titipan': list,
    'Belanja': (r, e) => ShopScreen(repository: r, event: e),
    'Laporan': (r, e) => ReportScreen(repository: r, event: e),
    'Form': (r, e) => OrderFormScreen(
      repository: r,
      event: e,
      contacts: const DeviceContactsSource(),
    ),
    'Rekening': (r, e) => AccountsScreen(repository: r),
    'Pembayaran': (r, e) => PaymentScreen(repository: r, event: e),
    'Barang ada': (r, e) => SendInfoScreen(repository: r, orderId: 'a'),
    'Tagih': (r, e) => BillSheet(repository: r, orderId: 'a'),
    'Refund': (r, e) => RefundScreen(repository: r, event: e),
  };
  for (final s in screens.entries) {
    for (final w in [320.0, 360.0]) {
      testWidgets('${s.key} muat di layar ${w.toInt()}', (t) async {
        const long = 'Siti Nurhaliza Rahmawati Kusumaningrum';
        final repo = await _repo([
          _o('a', customer: long, price: 12500000, fee: 1250000),
          _o('b', customer: long, paid: true),
          _o('c', customer: long, status: OrderStatus.kosong, paid: true),
          _o('d', customer: long, status: OrderStatus.dibeli, paid: true),
          _o('e', customer: long, price: 0, fee: 0, status: OrderStatus.baru),
        ]);
        await _pump(t, s.value, repo, size: Size(w, 640), bottom: 48);
        expect(t.takeException(), isNull);
        if (s.key == 'Titipan') {
          for (final v in ['Per brand', 'Per barang']) {
            await t.tap(find.text(v));
            await t.pumpAndSettle();
            expect(t.takeException(), isNull);
          }
        }
        if (s.key == 'Belanja') {
          await t.scrollUntilVisible(
            find.textContaining('Tampilkan belum transfer'),
            100,
            scrollable: find.byType(Scrollable).first,
          );
          await _tap(t, find.textContaining('Tampilkan belum transfer'));
          expect(t.takeException(), isNull);
        }
        // Gulir sampai bawah supaya semua isi ikut tersusun.
        final v = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        if (v.evaluate().isNotEmpty) {
          for (var i = 0; i < 6; i++) {
            await t.drag(v.first, const Offset(0, -400), warnIfMissed: false);
            await t.pumpAndSettle();
          }
          expect(t.takeException(), isNull);
        }
      });
    }
  }
}
