import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/app/app.dart';
import 'package:jastip_app/data/contacts_source.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';
import 'test_fonts.dart';

/// Alur selesai di tiap layar/sheet yang punya isian: setelah aksi selesai
/// (simpan, validasi gagal, ganti pilihan, batal), keyboard harus sudah turun.
bool _typing() {
  final f = FocusManager.instance.primaryFocus;
  return f?.context?.findAncestorWidgetOfExactType<EditableText>() != null ||
      f?.context?.widget is EditableText;
}

Future<void> _settle(WidgetTester t) async {
  await t.pumpAndSettle();
  await t.pump();
}

/// Ketuk kolom (seperti jari), lalu ketik.
Future<void> _type(WidgetTester t, Finder field, String text) async {
  await t.tap(field);
  await t.pump();
  await t.enterText(field, text);
  await t.pump();
  expect(_typing(), isTrue, reason: 'keyboard harus naik saat mengetik');
}

Future<JastipRepository> _app(WidgetTester t, {double height = 1688}) async {
  t.view.physicalSize = Size(780, height);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  final repo = await sampleRepository();
  await t.pumpWidget(
    JastipApp(
      repository: repo,
      contacts: _FakeContacts(),
      now: () => DateTime(2026, 11, 28),
    ),
  );
  await _settle(t);
  return repo;
}

Future<void> _openEvent(WidgetTester t) async {
  await t.tap(find.text('Bazaar Raya Collections').first);
  await _settle(t);
}

class _FakeContacts implements ContactsSource {
  @override
  Future<ContactsAccess> requestAccess() async => ContactsAccess.granted;

  @override
  Future<List<PhoneContact>> loadAll() async => const [
    PhoneContact('Hana Salsabila', '085722103344'),
  ];
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Bazaar baru: validasi gagal lalu simpan', (t) async {
    final repo = await _app(t);
    await t.tap(find.text('Bazaar baru'));
    await _settle(t);
    await _type(t, find.byType(TextField).last, 'Penyelenggara');
    await t.tap(find.text('Simpan bazaar')); // nama kosong -> galat
    await _settle(t);
    expect(find.text('Isi nama bazaarnya dulu'), findsOneWidget);
    expect(_typing(), isFalse);

    await _type(
      t,
      find.widgetWithText(TextField, 'Contoh: Hijab Fest Jakarta'),
      'Hijab Fest',
    );
    await t.tap(find.text('Simpan bazaar'));
    await _settle(t);
    expect(repo.events.any((e) => e.name == 'Hijab Fest'), isTrue);
    expect(_typing(), isFalse);
  });

  testWidgets('Cari bazaar: ketuk kartu bazaar menutup keyboard', (t) async {
    await _app(t);
    await _type(t, find.byType(TextField), 'raya');
    await t.tap(find.text('Bazaar Raya Collections').first);
    await _settle(t);
    expect(_typing(), isFalse);
  });

  testWidgets('Form titipan: validasi gagal, simpan, dan catatan', (t) async {
    final repo = await _app(t, height: 3200);
    await _openEvent(t);
    await t.tap(find.bySemanticsLabel('Tambah titipan'));
    await _settle(t);
    await _type(
      t,
      find.widgetWithText(TextField, 'Contoh: Abaya Kaftan Bordir'),
      'Abaya Uji',
    );
    await t.tap(find.text('Simpan titipan')); // pelanggan belum dipilih
    await _settle(t);
    expect(find.text('Pelanggan wajib dipilih dulu'), findsOneWidget);
    expect(_typing(), isFalse);

    // Pilih kontak: ketik di kolom cari, lalu ketuk hasilnya.
    await t.tap(find.text('Pilih dari kontak HP'));
    await _settle(t);
    await _type(t, find.byType(TextField), 'hana');
    await t.tap(find.text('Hana Salsabila'));
    await _settle(t);
    expect(_typing(), isFalse);

    await _type(
      t,
      find.widgetWithText(TextField, 'Mis. kalau habis, ganti warna lain'),
      'x',
    );
    await t.tap(find.text('Simpan titipan'));
    await _settle(t);
    expect(repo.allOrders.any((o) => o.name == 'Abaya Uji'), isTrue);
    expect(_typing(), isFalse);
  });

  testWidgets('Isi harga: simpan harga menutup keyboard', (t) async {
    final repo = await _app(t, height: 3200);
    await _openEvent(t);
    await t.tap(find.text('Belanja'));
    await _settle(t);
    final toggle = find.textContaining('Tampilkan belum transfer');
    if (toggle.evaluate().isNotEmpty) {
      await t.tap(toggle);
      await _settle(t);
    }
    final isi = find.text('Isi harga dulu');
    if (isi.evaluate().isEmpty) {
      markTestSkipped('data contoh tidak punya barang tanpa harga');
      return;
    }
    await t.tap(isi.first);
    await _settle(t);
    await _type(t, find.byType(TextField).at(0), '300000');
    await _type(t, find.byType(TextField).at(1), '30000');
    await t.tap(find.text('Simpan harga'));
    await _settle(t);
    expect(_typing(), isFalse);
    expect(repo.allOrders.any((o) => o.price == 300000), isTrue);
  });

  testWidgets('Biaya event: tambah biaya lain menutup keyboard', (t) async {
    final repo = await _app(t);
    await _openEvent(t);
    await t.tap(find.text('Laporan'));
    await _settle(t);
    await t.tap(find.text('Hasil'));
    await _settle(t);
    await t.tap(find.text('Biaya event ›'));
    await _settle(t);
    await t.tap(find.text('Biaya lain'));
    await _settle(t);
    await _type(t, find.byType(TextField).first, 'Tiket');
    await _type(t, find.byType(TextField).last, '25000');
    await t.tap(find.text('Tambah biaya'));
    await _settle(t);
    expect(repo.costsOf('e1').single.label, 'Tiket');
    expect(_typing(), isFalse);
  });

  testWidgets('Rekening: validasi gagal lalu simpan', (t) async {
    final repo = await _app(t, height: 3200);
    await _openEvent(t);
    await t.scrollUntilVisible(
      find.text('Pembayaran'),
      100,
      scrollable: find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    await _settle(t);
    await t.tap(find.text('Pembayaran'));
    await _settle(t);
    await t.tap(find.text('Rekening'));
    await _settle(t);
    await t.tap(find.textContaining('Tambah rekening atau e-wallet'));
    await _settle(t);
    await _type(t, find.byType(TextField).at(1), 'GoPay');
    await t.tap(find.text('Simpan rekening')); // nomor kosong
    await _settle(t);
    expect(_typing(), isFalse);
    await _type(t, find.byType(TextField).at(2), '08120000');
    await _type(t, find.byType(TextField).at(3), 'Ananda');
    await t.tap(find.text('Simpan rekening'));
    await _settle(t);
    expect(repo.accounts.single.bank, 'GoPay');
    expect(_typing(), isFalse);
  });

  testWidgets('Judul struk: ganti gaya dan simpan', (t) async {
    final repo = await _app(t);
    await t.tap(find.bySemanticsLabel('Pengaturan'));
    await _settle(t);
    await t.tap(find.text('Judul struk'));
    await _settle(t);
    await _type(t, find.byType(TextField), 'Jastip Nan');
    await t.tap(find.text('Fleksibel')); // tetap di layar yang sama
    await _settle(t);
    expect(_typing(), isFalse);
    await _type(t, find.byType(TextField), 'Jastip Nan 2');
    await t.tap(find.text('Simpan'));
    await _settle(t);
    expect(repo.receiptTitle, 'Jastip Nan 2');
    expect(_typing(), isFalse);
  });

  testWidgets('Edit titipan: ubah nama lalu Simpan perubahan', (t) async {
    final repo = await _app(t, height: 3200);
    await _openEvent(t);
    await t.tap(find.text('Per barang'));
    await _settle(t);
    final target = repo.allOrders.first;
    await t.tap(find.text(target.name).first);
    await _settle(t);
    await t.tap(find.text('Edit'));
    await _settle(t);
    expect(find.text('Ubah titipan'), findsOneWidget);
    await _type(t, find.widgetWithText(TextField, target.name), 'Nama Baru');
    await t.tap(find.text('Simpan perubahan'));
    await _settle(t);
    expect(repo.allOrders.any((o) => o.name == 'Nama Baru'), isTrue);
    expect(_typing(), isFalse);
  });

  testWidgets('Tempel WA: baca chat menutup keyboard', (t) async {
    await _app(t, height: 3200);
    await _openEvent(t);
    await t.tap(find.bySemanticsLabel('Tambah titipan'));
    await _settle(t);
    await t.tap(find.text('Tempel WA'));
    await _settle(t);
    await _type(t, find.byType(TextField).last, 'Nama barang: Abaya Tes');
    await t.tap(find.text('Baca chat'));
    await _settle(t);
    expect(_typing(), isFalse);
  });

  testWidgets('Cadangan: kata sandi tidak sama, keyboard turun', (t) async {
    await _app(t, height: 3200);
    await t.tap(find.bySemanticsLabel('Pengaturan'));
    await _settle(t);
    await t.tap(find.text('Cadangan data'));
    await _settle(t);
    await t.tap(find.text('Simpan cadangan').first);
    await _settle(t);
    await t.tap(find.text('Kunci dengan kata sandi').first);
    await _settle(t);
    await _type(t, find.byType(TextField).first, 'rahasia1');
    await _type(t, find.byType(TextField).last, 'beda');
    await t.tap(find.text('Buat cadangan'));
    await _settle(t);
    expect(_typing(), isFalse);
  });
}
