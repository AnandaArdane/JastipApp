import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/app/app.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/features/orders/order.dart';
import 'package:material_ui/material_ui.dart';

import 'sample_data.dart';
import 'test_fonts.dart';

final _today = DateTime(2026, 11, 28);

Future<JastipRepository> _repo() async {
  final repo = JastipRepository(
    MemoryStore(
      events: [
        ...sampleEvents,
        JastipEvent(
          id: 'e3',
          name: 'Bazaar Akhir Tahun',
          organizer: 'Muslimah Fair',
          start: DateTime(2026, 12, 10),
          endDate: DateTime(2026, 12, 12),
        ),
        JastipEvent(
          id: 'e2',
          name: 'White Spot Oktober',
          organizer: 'The White Spot',
          start: DateTime(2026, 10, 2),
          endDate: DateTime(2026, 10, 4),
        ),
      ],
      orders: [
        ...sampleOrders,
        const Order(
          eventId: 'e2',
          name: 'Abaya Crepe',
          brand: 'Azane',
          size: 'M',
          customer: 'Nadia',
          status: OrderStatus.dibeli,
          price: 520000,
          fee: 40000,
          paid: true,
        ),
        const Order(
          eventId: 'e2',
          name: 'Pashmina',
          brand: 'Azane',
          size: 'All',
          customer: 'Sekar',
          status: OrderStatus.dibeli,
          price: 99000,
          fee: 15000,
          paid: true,
        ),
      ],
    ),
  );
  await repo.load();
  return repo;
}

Future<void> _open(WidgetTester tester, JastipRepository repo) async {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(JastipApp(repository: repo, now: () => _today));
  await tester.pump();
}

void main() {
  setUpAll(loadAppFonts);

  test('fase bazaar dan hitung hari', () {
    final e = sampleEvents.first; // 27–29 Nov 2026
    expect(e.phaseOn(DateTime(2026, 11, 26)), EventPhase.upcoming);
    expect(e.phaseOn(DateTime(2026, 11, 27)), EventPhase.live);
    expect(e.phaseOn(DateTime(2026, 11, 29, 23)), EventPhase.live);
    expect(e.phaseOn(DateTime(2026, 11, 30)), EventPhase.done);
    expect(e.daysUntil(DateTime(2026, 11, 20)), 7);
    expect(e.dayOfTotal(DateTime(2026, 11, 28)), (2, 3));
    expect(e.dayBlock, '27–29');
    expect(e.monthBlock, 'NOV');
  });

  testWidgets('daftar bazaar: kelompok, total fee, dan cari', (tester) async {
    await _open(tester, await _repo());

    expect(find.text('SEDANG BERLANGSUNG'), findsOneWidget);
    expect(find.text('AKAN DATANG'), findsOneWidget);
    expect(find.text('SELESAI'), findsOneWidget);
    expect(find.text('THE WHITE SPOT · HARI 2 DARI 3'), findsOneWidget);
    expect(find.text('H-12'), findsOneWidget);
    expect(find.text('2–4'), findsOneWidget);
    expect(find.text('3 titipan · 2 dibeli'), findsNothing);
    expect(find.text('2 titipan · 2 dibeli'), findsOneWidget);
    // Fee dibeli: 80rb (e1) + 55rb (e2).
    expect(find.text('Rp135.000'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'akhir');
    await tester.pump();
    expect(find.text('Bazaar Akhir Tahun'), findsOneWidget);
    expect(find.text('Bazaar Raya Collections'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('Tidak ada bazaar yang cocok.'), findsOneWidget);
  });

  testWidgets('belum ada bazaar: tampil petunjuk, lalu buat bazaar baru', (
    tester,
  ) async {
    final repo = JastipRepository(MemoryStore());
    await repo.load();
    await _open(tester, repo);
    expect(find.textContaining('Belum ada bazaar'), findsOneWidget);

    await tester.tap(find.text('Bazaar baru'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan bazaar'));
    await tester.pump();
    expect(find.text('Isi nama bazaarnya dulu'), findsOneWidget);
    expect(repo.events, isEmpty);

    await tester.enterText(
      find.widgetWithText(TextField, 'Contoh: Hijab Fest Jakarta'),
      'Hijab Fest Jakarta',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Contoh: Muslimah Fair'),
      'Muslimah Fair',
    );
    await tester.tap(find.text('Simpan bazaar'));
    await tester.pumpAndSettle();

    expect(repo.events.single.name, 'Hijab Fest Jakarta');
    expect(repo.events.single.organizer, 'Muslimah Fair');
    expect(find.text('Hijab Fest Jakarta ditambahkan'), findsOneWidget);
    // Dibuat hari ini, jadi masuk "Sedang berlangsung".
    expect(find.text('SEDANG BERLANGSUNG'), findsOneWidget);
  });
}
