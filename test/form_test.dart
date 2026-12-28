import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/data/contacts_source.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/features/orders/order.dart';
import 'package:jastip_app/features/orders/order_list_screen.dart';
import 'package:jastip_app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';
import 'test_fonts.dart';

class FakeContacts implements ContactsSource {
  FakeContacts({this.access = ContactsAccess.granted});

  ContactsAccess access;

  @override
  Future<ContactsAccess> requestAccess() async => access;

  @override
  Future<List<PhoneContact>> loadAll() async => const [
    PhoneContact('Aisyah Rahma', '081233001122'),
    PhoneContact('Hana Salsabila', '085722103344'),
    PhoneContact('Nadia Putri', '081234567890'),
  ];
}

Future<JastipRepository> _open(
  WidgetTester tester,
  FakeContacts contacts,
) async {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final repo = await sampleRepository();
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: OrderListScreen(
        repository: repo,
        event: repo.events.first,
        contacts: contacts,
      ),
    ),
  );
  await tester.pump();
  await tester.tap(find.bySemanticsLabel('Tambah titipan'));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('titipan baru: pilih kontak, isi form, simpan', (tester) async {
    final repo = await _open(tester, FakeContacts());
    expect(find.text('Titipan baru'), findsOneWidget);

    // Nama barang wajib; pelanggan wajib dari kontak.
    await tester.tap(find.text('Simpan titipan'));
    await tester.pump();
    expect(find.text('Isi nama barangnya dulu'), findsOneWidget);
    expect(find.text('Pelanggan wajib dipilih dulu'), findsOneWidget);

    await tester.tap(find.text('Pilih dari kontak HP'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih pelanggan'), findsOneWidget);
    // Kontak yang pernah titip diberi penanda.
    expect(find.text('PERNAH TITIP'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'hana');
    await tester.pump();
    expect(find.text('Aisyah Rahma'), findsNothing);
    await tester.tap(find.text('Hana Salsabila'));
    await tester.pumpAndSettle();
    expect(find.text('0857 2210 3344'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Contoh: Abaya Kaftan Bordir'),
      'Abaya Kaftan Bordir',
    );
    await tester.tap(find.text('XL'));
    await tester.dragUntilVisible(
      find.text('Isi'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await tester.tap(find.text('Isi'));
    await tester.pump();
    await tester.dragUntilVisible(
      find.text('Fee 30rb'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    // Kolom Catatan menambah tinggi form: geser lagi supaya chip tidak
    // tertutup tombol Simpan di bawah.
    await tester.drag(find.byType(ListView).first, const Offset(0, -150));
    await tester.pump();
    await tester.tap(find.text('Fee 30rb'));
    await tester.pump();
    await tester.tap(find.text('Simpan titipan'));
    await tester.pumpAndSettle();

    final saved = repo.allOrders.last;
    expect(saved.name, 'Abaya Kaftan Bordir');
    expect(saved.customer, 'Hana Salsabila');
    expect(saved.wa, '085722103344');
    expect(saved.size, 'XL');
    expect(saved.fee, 30000);
    expect(saved.price, 0);
    expect(saved.status, OrderStatus.baru);
    expect(saved.eventId, 'e1');
    expect(find.text('Titipan Abaya Kaftan Bordir disimpan'), findsOneWidget);
  });

  testWidgets('Tempel WA mengisi form', (tester) async {
    await _open(tester, FakeContacts());
    await tester.tap(find.text('Tempel WA'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      'Nama barang: Gamis Syari\nBrand: Ratu Bilqis\nUkuran: L\nVariasi: Navy\nHarga: 425rb',
    );
    await tester.tap(find.text('Baca chat'));
    await tester.pumpAndSettle();
    expect(find.text('1 barang terbaca dari chat'), findsOneWidget);
    expect(find.text('Gamis Syari'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('425.000'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    expect(find.text('425.000'), findsOneWidget);
  });

  testWidgets('izin kontak ditolak: bisa ketik manual', (tester) async {
    final repo = await _open(
      tester,
      FakeContacts(access: ContactsAccess.denied),
    );
    await tester.tap(find.text('Pilih dari kontak HP'));
    await tester.pumpAndSettle();
    expect(find.text('Izin kontak belum diberikan'), findsOneWidget);
    await tester.tap(find.text('Ketik manual'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, '').first, 'Bu Tika');
    await tester.enterText(
      find.widgetWithText(TextField, '').last,
      '081200001111',
    );
    await tester.tap(find.text('Pakai pelanggan ini'));
    await tester.pumpAndSettle();
    expect(find.text('Bu Tika'), findsOneWidget);
    expect(repo.allOrders.length, 10);
  });

  testWidgets('ubah titipan dari detail', (tester) async {
    final repo = await sampleRepository();
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: OrderListScreen(
          repository: repo,
          event: repo.events.first,
          contacts: FakeContacts(),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Per barang'));
    await tester.pump();
    await tester.tap(find.text('Gamis Umroh Syari'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah titipan'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Gamis Umroh Syari'),
      'Gamis Umroh Premium',
    );
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    expect(repo.orderById('3')!.name, 'Gamis Umroh Premium');
    expect(repo.orderById('3')!.status, OrderStatus.baru);
    expect(repo.allOrders.length, 10);
  });
}
