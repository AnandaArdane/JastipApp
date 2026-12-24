import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/app/app.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/features/orders/order.dart';
import 'package:jastip_app/features/payment/payment_message.dart';
import 'package:jastip_app/widgets/press_scale.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'sample_data.dart';
import 'test_fonts.dart';

Future<JastipRepository> _repo() async {
  final repo = JastipRepository(
    MemoryStore(events: sampleEvents, orders: sampleOrders),
  );
  await repo.load();
  // Satu barang Ada tanpa harga, nomor WA terisi.
  final o = repo.ordersOf('e1').firstWhere((o) => o.status == OrderStatus.baru);
  await repo.saveOrder(
    o
        .copyWith(price: 0, fee: 0, wa: '081234567890', customer: 'Tester Satu')
        .withStatus(OrderStatus.tersedia),
  );
  return repo;
}

void main() {
  setUpAll(loadAppFonts);

  test('Pesan WA memuat harga, total, rekening dan catatan', () {
    const o = Order(
      name: 'French Khimar Ceruty',
      brand: 'Sundara Exclusive',
      variant: 'Dusty pink',
      size: 'All size',
      customer: 'Nadia Putri',
    );
    final msg = buildPaymentMessage(
      order: o,
      price: 159000,
      fee: 20000,
      account: const BankAccount(
        bank: 'BCA',
        number: '1234567890',
        holder: 'Ananda',
      ),
      note: 'Kirim bukti ya kak.',
    );
    expect(
      msg,
      startsWith(
        'Halo kak Nadia, French Khimar Ceruty (Sundara Exclusive, Dusty pink, All size) ADA',
      ),
    );
    expect(msg, contains('Harga barang: Rp159.000'));
    expect(msg, contains('Fee jastip: Rp20.000'));
    expect(msg, contains('Total: Rp179.000'));
    expect(msg, contains('BCA 1234567890'));
    expect(msg, contains('a.n. Ananda'));
    expect(msg, endsWith('Kirim bukti ya kak.'));
  });

  test(
    'Rekening: pertama jadi default, hapus default memindahkannya',
    () async {
      final repo = JastipRepository(MemoryStore());
      await repo.load();
      final a = await repo.addAccount(
        const BankAccount(bank: 'BCA', number: '1', holder: 'X'),
      );
      final b = await repo.addAccount(
        const BankAccount(bank: 'GoPay', number: '2', holder: 'X'),
      );
      expect(repo.defaultAccount!.id, a.id);
      await repo.setDefaultAccount(b.id);
      expect(repo.defaultAccount!.id, b.id);
      await repo.deleteAccount(b.id);
      expect(repo.defaultAccount!.id, a.id);
      expect(repo.accounts.length, 1);
    },
  );

  testWidgets('Kirim info: wajib harga, kirim via WA, jadi menunggu transfer', (
    t,
  ) async {
    t.view.physicalSize = const Size(780, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final repo = await _repo();
    await repo.addAccount(
      const BankAccount(bank: 'BCA', number: '1234567890', holder: 'Ananda'),
    );
    final target = repo
        .ordersOf('e1')
        .firstWhere((o) => o.status == OrderStatus.tersedia && o.price == 0);
    final launched = <Uri>[];
    String? clip;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async {
        if (c.method == 'Clipboard.setData') {
          clip = (c.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await t.pumpWidget(
      JastipApp(
        repository: repo,
        now: () => DateTime(2026, 11, 28),
        launcher: (u, {mode = LaunchMode.platformDefault}) async {
          launched.add(u);
          return true;
        },
      ),
    );
    await t.pump();
    await t.tap(find.text('Bazaar Raya Collections').first);
    await t.pumpAndSettle();
    await t.tap(find.text(target.name));
    await t.pumpAndSettle();

    final send = find.text('Kirim info harga dan transfer ke WA');
    await t.tap(send.first);
    await t.pumpAndSettle();
    expect(find.text('Barang ada'), findsOneWidget);

    // Harga kosong: ditolak.
    await t.tap(find.text('Kirim via WhatsApp'));
    await t.pumpAndSettle();
    expect(launched, isEmpty);
    expect(find.text('Isi harga barang dulu'), findsOneWidget);

    await t.enterText(find.byType(TextField).at(0), '159000');
    await t.enterText(find.byType(TextField).at(1), '20000');
    await t.pump();
    expect(find.textContaining('Total: Rp179.000'), findsOneWidget);

    await t.tap(find.text('Salin pesan'));
    await t.pump();
    expect(clip, contains('Total: Rp179.000'));

    await t.tap(find.text('Kirim via WhatsApp'));
    await t.pumpAndSettle();
    expect(
      launched.single.toString(),
      startsWith('https://wa.me/6281234567890?text='),
    );
    final saved = repo.orderById(target.id)!;
    expect(saved.price, 159000);
    expect(saved.fee, 20000);
    expect(saved.infoSentAt, isNotNull);
    expect(saved.awaitingPayment, isTrue);
    expect(find.text('Kirim ulang'), findsOneWidget);

    // Lihat menunggu transfer -> Sudah transfer.
    await t.tap(find.text('Lihat menunggu transfer'));
    await t.pumpAndSettle();
    expect(find.text('Pembayaran'), findsOneWidget);
    expect(find.text('Sudah transfer'), findsOneWidget);
    await t.tap(find.text('Sudah transfer'));
    await t.pumpAndSettle();
    expect(repo.orderById(target.id)!.paid, isTrue);
    expect(repo.orderById(target.id)!.paidWaiting, isTrue);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  testWidgets('Rekening: tambah dan hapus', (t) async {
    t.view.physicalSize = const Size(780, 3200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final repo = await _repo();
    await t.pumpWidget(
      JastipApp(repository: repo, now: () => DateTime(2026, 11, 28)),
    );
    await t.pump();
    await t.tap(find.text('Bazaar Raya Collections').first);
    await t.pumpAndSettle();
    // Chip Pembayaran ada di ujung baris filter Titipan.
    await t.scrollUntilVisible(
      find.text('Pembayaran ›'),
      100,
      scrollable: find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Pembayaran ›'));
    await t.pumpAndSettle();
    await t.tap(find.text('Rekening'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Tambah rekening atau e-wallet'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(1), 'GoPay');
    await t.enterText(find.byType(TextField).at(2), '08120000');
    await t.enterText(find.byType(TextField).at(3), 'Ananda');
    await t.tap(find.text('Simpan rekening'));
    await t.pumpAndSettle();
    expect(repo.accounts.single.bank, 'GoPay');
    expect(repo.accounts.single.isDefault, isTrue);
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is PressScale && w.semanticLabel == 'Hapus rekening GoPay',
      ),
    );
    await t.pumpAndSettle();
    expect(repo.accounts, isEmpty);
  });
}
