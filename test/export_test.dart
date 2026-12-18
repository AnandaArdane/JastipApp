import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/data/report_export.dart';
import 'package:jastip_app/features/orders/order.dart';

import 'sample_data.dart';

Future<JastipRepository> _repo() async {
  final repo = JastipRepository(
    MemoryStore(
      events: sampleEvents,
      orders: [
        for (final o in sampleOrders)
          o.status == OrderStatus.dibeli ? o.copyWith(paid: true) : o,
      ],
      costs: const [
        EventCost(id: 'k1', eventId: 'e1', label: 'Tiket', amount: 50000),
        EventCost(
          id: 'k2',
          eventId: 'e1',
          label: '=Parkir, "VIP"',
          amount: 20000,
        ),
      ],
    ),
  );
  await repo.load();
  return repo;
}

void main() {
  test('sheet: judul, jumlah baris, angka, dan total laporan', () async {
    final repo = await _repo();
    final s = ReportSheets.fromRepository(repo).sheets;
    expect(s.keys, ['Titipan', 'Bazaar', 'Biaya', 'Rekap brand', 'Pelanggan']);
    expect(s['Titipan']!, hasLength(11)); // judul + 10 titipan
    final head = s['Titipan']!.first;
    expect(head, contains('Nomor WA'));
    final price = head.indexOf('Harga');
    expect(s['Titipan']![1][price], isA<int>());
    // Bazaar: fee, belanja, biaya, untung sama dengan Laporan.
    final r = EventReportLike(repo);
    final b = s['Bazaar']![1];
    expect(b[6], r.spend);
    expect(b[7], r.fee);
    expect(b[8], 70000);
    expect(b[9], r.fee - 70000);
    expect(s['Biaya']!, hasLength(3));
    expect(s['Pelanggan']!.length, repo.customers.length + 1);
  });

  test('tanpa nomor WA: kolom nomor tidak ada', () async {
    final repo = await _repo();
    final s = ReportSheets.fromRepository(repo, includeWa: false).sheets;
    expect(s['Titipan']!.first, isNot(contains('Nomor WA')));
    expect(s['Pelanggan']!.first, isNot(contains('Nomor WA')));
    expect(
      s['Titipan']!.skip(1).expand((r) => r).any((v) => v == '081234567890'),
      isFalse,
    );
  });

  test('pilih bazaar tertentu', () async {
    final repo = await _repo();
    final s = ReportSheets.fromRepository(repo, eventIds: {'tidak-ada'}).sheets;
    expect(s['Titipan']!, hasLength(1));
  });

  test('xlsx bisa dibuka lagi dan angkanya angka', () async {
    final repo = await _repo();
    final bytes = ReportSheets.fromRepository(repo).toXlsx();
    final book = Excel.decodeBytes(bytes);
    expect(book.tables.keys, containsAll(['Titipan', 'Bazaar', 'Biaya']));
    final rows = book['Titipan'].rows;
    expect(rows, hasLength(11));
    expect(rows.first.first?.value.toString(), 'Bazaar');
    final priceCol = [for (final c in rows.first) c?.value.toString()]
        .indexOf('Harga');
    expect(rows[1][priceCol]?.value, isA<IntCellValue>());
    expect((rows[1][priceCol]!.value as IntCellValue).value, 589000);
  });

  test(
    'csv zip: satu file per sheet, BOM, kutip, dan rumus dinetralkan',
    () async {
      final repo = await _repo();
      final zip = ZipDecoder().decodeBytes(
        ReportSheets.fromRepository(repo).toCsvZip(),
      );
      expect(zip.files.map((f) => f.name), contains('Titipan.csv'));
      final biaya = zip.files.firstWhere((f) => f.name == 'Biaya.csv');
      final bytes = biaya.content as List<int>;
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final text = utf8.decode(bytes.skip(3).toList());
      expect(text, contains('"\'=Parkir, ""VIP"""'));
      expect(text.split('\r\n').first, 'Bazaar,Biaya,Jumlah');
    },
  );
}

/// Angka laporan dihitung dengan cara yang sama seperti layar Laporan.
class EventReportLike {
  EventReportLike(JastipRepository repo)
    : spend = repo
          .ordersOf('e1')
          .where((o) => o.status == OrderStatus.dibeli)
          .fold(0, (s, o) => s + o.price),
      fee = repo
          .ordersOf('e1')
          .where((o) => o.status == OrderStatus.dibeli)
          .fold(0, (s, o) => s + o.fee);
  final int spend;
  final int fee;
}
