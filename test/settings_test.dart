import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/features/events/event_list_screen.dart';
import 'package:jastip_app/features/payment/payment_message.dart';
import 'package:jastip_app/theme/app_theme.dart';
import 'package:jastip_app/widgets/press_scale.dart';
import 'package:material_ui/material_ui.dart';

import 'sample_data.dart';
import 'test_fonts.dart';

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is PressScale && w.semanticLabel == label);

void main() {
  setUpAll(loadAppFonts);

  String struk(String title, ReceiptStyle style) => buildReceiptMessage(
    orders: [sampleOrders.first],
    date: DateTime(2026, 12, 24),
    title: title,
    style: style,
  );

  test('judul dipakai di kedua gaya, huruf besar', () {
    expect(struk('Jastip Nan', ReceiptStyle.struk), contains('JASTIP NAN'));
    expect(
      struk('Jastip Nan', ReceiptStyle.fleksibel),
      contains('*JASTIP NAN*'),
    );
  });

  test('judul kosong tidak meninggalkan baris kosong', () {
    for (final s in ReceiptStyle.values) {
      final lines = struk('  ', s).split('\n');
      expect(lines.take(3).any((l) => l.trim().isEmpty), isFalse);
      expect(lines.take(3).join(), isNot(contains('**')));
    }
  });

  test('tanda format WhatsApp dibuang dan panjang dibatasi', () {
    expect(cleanReceiptTitle(' ```Jastip*\n _Nan_~ '), 'Jastip Nan');
    expect(cleanReceiptTitle('A' * 50), hasLength(32));
  });

  test('judul tersimpan, termasuk kalau dikosongkan', () async {
    final store = MemoryStore();
    final a = JastipRepository(store);
    await a.load();
    expect(a.receiptTitle, 'Titipan Abaya');
    await a.saveReceiptTitle('Jastip Nan');
    final b = JastipRepository(store);
    await b.load();
    expect(b.receiptTitle, 'Jastip Nan');
    await b.saveReceiptTitle('');
    final c = JastipRepository(store);
    await c.load();
    expect(c.receiptTitle, '');
  });

  for (final width in [320.0, 390.0]) {
    testWidgets('gear, Pengaturan, ubah judul struk, lebar $width', (t) async {
      t.view.physicalSize = Size(width, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final repo = JastipRepository(
        MemoryStore(events: sampleEvents, orders: sampleOrders),
      );
      await repo.load();
      await t.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: EventListScreen(
            repository: repo,
            now: () => DateTime(2026, 11, 28),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('backup-reminder')), findsOneWidget);
      await t.tap(_button('Pengaturan'));
      await t.pumpAndSettle();
      expect(find.text('Belum ada rekening'), findsOneWidget);
      expect(find.text('Perlu dicadangkan'), findsOneWidget);

      await t.tap(find.text('Judul struk'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Jastip Nan');
      await t.pump();
      expect(find.text('10/32'), findsOneWidget);
      expect(find.textContaining('JASTIP NAN'), findsOneWidget);
      await t.tap(find.text('Fleksibel'));
      await t.pump();
      expect(find.text('JASTIP NAN'), findsOneWidget);
      await t.tap(find.text('Simpan'));
      await t.pumpAndSettle();
      expect(repo.receiptTitle, 'Jastip Nan');
      expect(find.text('JASTIP NAN'), findsOneWidget);
      expect(find.text('Judul struk disimpan'), findsOneWidget);

      // Kembali tanpa menyimpan tidak mengubah apa pun.
      await t.tap(find.text('Judul struk'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Salah');
      await t.tap(_button('Kembali').last);
      await t.pumpAndSettle();
      expect(repo.receiptTitle, 'Jastip Nan');

      await t.tap(find.text('Cadangan data'));
      await t.pumpAndSettle();
      expect(find.text('Simpan cadangan'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
    });
  }
}
