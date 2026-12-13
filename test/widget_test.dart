import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/app/app.dart';

void main() {
  testWidgets('App menampilkan judul', (tester) async {
    await tester.pumpWidget(const JastipApp());
    expect(find.text('Catatan Jastip'), findsOneWidget);
  });
}
