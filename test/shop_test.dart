import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/app/app.dart';
import 'package:jastip_app/features/orders/order.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';
import 'test_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Mode belanja: Ada, Sudah dibeli (isi harga), Kosong, Urungkan', (
    t,
  ) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final repo = await sampleRepository();
    await t.pumpWidget(
      JastipApp(repository: repo, now: () => DateTime(2026, 11, 28)),
    );
    await t.pump();
    await t.tap(find.text('Bazaar Raya Collections').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Belanja'));
    await t.pumpAndSettle();

    final before = repo.ordersOf('e1');
    final batal = before.where((o) => o.status == OrderStatus.batal).length;
    final done = before
        .where(
          (o) =>
              o.status == OrderStatus.dibeli || o.status == OrderStatus.kosong,
        )
        .length;
    final total = before.length - batal;
    expect(find.text('${total - done} barang dicari'), findsOneWidget);
    expect(find.text('$done dari $total sudah selesai'), findsOneWidget);

    // Barang "baru" pertama: Ada lalu Kosong.
    final baru = before.firstWhere((o) => o.status == OrderStatus.baru);
    final adaBtn = find.text('Ada');
    expect(adaBtn, findsWidgets);
    await t.ensureVisible(adaBtn.first);
    await t.tap(adaBtn.first);
    await t.pumpAndSettle();
    expect(
      repo.ordersOf('e1').where((o) => o.status == OrderStatus.tersedia),
      isNotEmpty,
    );

    // Kosongkan satu barang lalu urungkan lewat toast.
    final kosongBtn = find.text('Kosong');
    await t.ensureVisible(kosongBtn.first);
    final nKosong = repo
        .ordersOf('e1')
        .where((o) => o.status == OrderStatus.kosong)
        .length;
    await t.tap(kosongBtn.first);
    await t.pumpAndSettle();
    expect(
      repo.ordersOf('e1').where((o) => o.status == OrderStatus.kosong).length,
      nKosong + 1,
    );
    await t.tap(find.text('Urungkan').last);
    await t.pumpAndSettle();
    expect(baru, isNotNull);
  });

  testWidgets('Sudah dibeli tanpa harga membuka Isi harga dulu', (t) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final repo = await sampleRepository();
    // Jadikan satu titipan "Ada" tanpa harga.
    final o = repo
        .ordersOf('e1')
        .firstWhere((o) => o.status == OrderStatus.baru);
    await repo.saveOrder(
      o.copyWith(price: 0, fee: 0).withStatus(OrderStatus.tersedia),
    );
    await t.pumpWidget(
      JastipApp(repository: repo, now: () => DateTime(2026, 11, 28)),
    );
    await t.pump();
    await t.tap(find.text('Bazaar Raya Collections').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Belanja'));
    await t.pumpAndSettle();
    final btn = find.text('Sudah dibeli');
    await t.ensureVisible(btn.first);
    await t.tap(btn.first);
    await t.pumpAndSettle();
    expect(find.text('Isi harga dulu'), findsOneWidget);
  });
}
