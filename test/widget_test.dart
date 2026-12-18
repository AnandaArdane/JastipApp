import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/app/app.dart';
import 'package:jastip_app/data/jastip_repository.dart';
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

    expect(find.text('27–29 Nov · 10 titipan'), findsOneWidget);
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
}
