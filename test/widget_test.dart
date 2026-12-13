import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:jastip_app/app/app.dart';

import 'test_app.dart';
import 'test_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Menampilkan daftar pesanan dan filter status', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(JastipApp(repository: await sampleRepository()));
    await tester.pump();

    expect(find.text('Bazaar Raya Collections'), findsOneWidget);
    expect(find.text('Abaya Premium Crinkle'), findsOneWidget);

    // Filter "Kosong" hanya menyisakan barang berstatus kosong.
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

    // Cari yang tidak ada.
    await tester.drag(find.byType(ListView).first, const Offset(500, 0));
    await tester.pump();
    await tester.tap(find.text('Semua'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('Nggak ketemu'), findsOneWidget);
  });
}
