import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/app/app.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/widgets/keyboard_guard.dart';
import 'package:material_ui/material_ui.dart';

import 'sample_data.dart';
import 'test_fonts.dart';

/// True kalau ada isian teks yang sedang fokus (artinya keyboard iOS naik).
bool _typing(WidgetTester t) {
  final f = FocusManager.instance.primaryFocus;
  return f?.context?.findAncestorWidgetOfExactType<EditableText>() != null;
}

Future<void> _open(WidgetTester t) async {
  t.view.physicalSize = const Size(780, 1688);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  final repo = JastipRepository(
    MemoryStore(events: sampleEvents, orders: sampleOrders),
  );
  await repo.load();
  await t.pumpWidget(
    JastipApp(repository: repo, now: () => DateTime(2026, 11, 28)),
  );
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('tampilan awal: tidak ada isian yang fokus', (t) async {
    await _open(t);
    expect(_typing(t), isFalse);
  });

  testWidgets('fokus tidak kembali ke kolom cari setelah layar ditutup', (
    t,
  ) async {
    await _open(t);
    await t.tap(find.byType(TextField));
    await t.pump();
    expect(_typing(t), isTrue);
    await t.enterText(find.byType(TextField), 'raya');
    await t.pump();

    // Buka layar lain lewat ketukan pada kartu bazaar, lalu kembali.
    await t.tap(find.text('Bazaar Raya Collections'));
    await t.pumpAndSettle();
    expect(_typing(t), isFalse);
    t.state<NavigatorState>(find.byType(Navigator)).pop();
    await t.pumpAndSettle();
    expect(_typing(t), isFalse);
  });

  testWidgets('keyboard turun setelah sheet ditutup', (t) async {
    await _open(t);
    await t.tap(find.text('Bazaar baru'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextField, 'Contoh: Hijab Fest Jakarta'));
    await t.pump();
    expect(_typing(t), isTrue);

    await t.tapAt(const Offset(200, 100)); // scrim
    await t.pumpAndSettle();
    expect(_typing(t), isFalse);
  });

  testWidgets('ketuk di luar isian menutup keyboard', (t) async {
    await _open(t);
    await t.tap(find.byType(TextField));
    await t.pump();
    expect(_typing(t), isTrue);
    await t.tapAt(const Offset(200, 30));
    await t.pump();
    expect(_typing(t), isFalse);
  });

  group('ketuk di luar isian', () {
    Future<void> pumpForm(WidgetTester t) => t.pumpWidget(
      MaterialApp(
        home: TapOutsideToDismiss(
          child: Scaffold(
            body: ListView(
              children: [
                const TextField(key: Key('a')),
                const TextField(key: Key('b')),
                GestureDetector(
                  onTap: () {},
                  child: const SizedBox(
                    key: Key('tombol'),
                    height: 48,
                    child: Text('Simpan'),
                  ),
                ),
                const SizedBox(height: 1500),
              ],
            ),
          ),
        ),
      ),
    );

    testWidgets('mengetuk tombol menutup keyboard', (t) async {
      await pumpForm(t);
      await t.tap(find.byKey(const Key('a')));
      await t.pump();
      expect(_typing(t), isTrue);
      await t.tap(find.byKey(const Key('tombol')));
      await t.pump();
      await t.pump();
      expect(_typing(t), isFalse);
    });

    testWidgets('pindah ke isian lain tidak menutup keyboard', (t) async {
      await pumpForm(t);
      await t.tap(find.byKey(const Key('a')));
      await t.pump();
      await t.tap(find.byKey(const Key('b')));
      await t.pump();
      await t.pump();
      expect(_typing(t), isTrue);
    });

    testWidgets('menggulir daftar tidak menutup keyboard', (t) async {
      await pumpForm(t);
      await t.tap(find.byKey(const Key('a')));
      await t.pump();
      await t.drag(find.byKey(const Key('tombol')), const Offset(0, -200));
      await t.pump();
      await t.pump();
      expect(_typing(t), isTrue);
    });
  });
}
