import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/data/excel_import.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/data/report_export.dart';
import 'package:jastip_app/features/orders/order.dart';

import 'sample_data.dart';

Future<JastipRepository> _sample() async {
  final repo = JastipRepository(
    MemoryStore(
      events: sampleEvents,
      orders: [
        for (final o in sampleOrders)
          o.status == OrderStatus.dibeli ? o.copyWith(paid: true) : o,
      ],
      costs: const [
        EventCost(id: 'k1', eventId: 'e1', label: 'Tiket', amount: 50000),
      ],
    ),
  );
  await repo.load();
  return repo;
}

Future<JastipRepository> _empty() async {
  final repo = JastipRepository(MemoryStore());
  await repo.load();
  return repo;
}

/// Excel buatan tangan: baris pertama judul kolom.
List<int> _book(Map<String, List<List<Object?>>> sheets) {
  final book = Excel.createExcel();
  final first = book.getDefaultSheet()!;
  var renamed = false;
  for (final e in sheets.entries) {
    if (!renamed) {
      book.rename(first, e.key);
      renamed = true;
    }
    for (final r in e.value) {
      book[e.key].appendRow([
        for (final v in r)
          switch (v) {
            null => null,
            int n => IntCellValue(n),
            double n => DoubleCellValue(n),
            _ => TextCellValue('$v'),
          },
      ]);
    }
  }
  return book.encode()!;
}

void main() {
  group('bolak-balik dengan ekspor aplikasi', () {
    test('ekspor lalu impor ke aplikasi kosong: isi sama', () async {
      final src = await _sample();
      final xlsx = ReportSheets.fromRepository(src).toXlsx();
      final dst = await _empty();
      final plan = ExcelImport.read(xlsx).plan(dst);
      expect(plan.problems, isEmpty);
      expect(plan.toAdd, hasLength(src.allOrders.length));
      expect(plan.newEventNames.toSet(), {for (final e in src.events) e.name});
      final r = await plan.apply(dst);
      expect(r.orders, src.allOrders.length);
      expect(r.events, src.events.length);
      expect(r.costs, 1);
      expect(dst.allOrders, hasLength(src.allOrders.length));
      // Tiap titipan: nama, status, harga, fee, dan pelanggan sama.
      String sig(JastipRepository r, Order o) =>
          '${r.eventById(o.eventId)!.name}|${o.customer}|${o.brand}|${o.name}|'
          '${o.size}|${o.variant}|${o.price}|${o.fee}|${o.status.name}|${o.paid}';
      expect(
        [for (final o in dst.allOrders) sig(dst, o)]..sort(),
        [for (final o in src.allOrders) sig(src, o)]..sort(),
      );
      // Tanggal bazaar ikut terbaca.
      final e1 = src.events.first;
      final got = dst.events.firstWhere((e) => e.name == e1.name);
      expect(got.start, e1.start);
      expect(got.end, e1.end);
      // Nomor WA yang sama jadi satu pelanggan.
      expect(dst.customers.length, src.customers.length);
    });

    test('impor ulang file yang sama: semua dilewati', () async {
      final repo = await _sample();
      final xlsx = ReportSheets.fromRepository(repo).toXlsx();
      final plan = ExcelImport.read(xlsx).plan(repo);
      expect(plan.toAdd, isEmpty);
      expect(plan.duplicates, hasLength(repo.allOrders.length));
      expect(plan.costsToAdd, isEmpty);
      expect(plan.costDuplicates, 1);
      expect(plan.newEventNames, isEmpty);
      expect(plan.hasWork, isFalse);
    });
  });

  group('Excel buatan tangan', () {
    final head = [
      'Tanggal',
      'Nama',
      'No HP',
      'Merek',
      'Barang',
      'Size',
      'Warna',
      'Harga',
      'Fee jastip',
      'Status',
      'Lunas',
    ];

    test('judul kolom lain, angka dan teks rupiah, status', () async {
      final bytes = _book({
        'Sheet1': [
          head,
          [
            '1 Des',
            'Siti',
            81234567890,
            'Aira',
            'Abaya Rania',
            'M',
            'Hitam',
            'Rp589.000',
            '25rb',
            'Dibeli',
            'Ya',
          ],
          [
            null,
            'Dewi',
            '0813-1111-2222',
            'Zahra',
            'Pashmina',
            null,
            'Navy',
            150000,
            10000,
            'Ada',
            'Belum',
          ],
          [
            null,
            'Rina',
            null,
            null,
            'Cadar',
            null,
            null,
            null,
            null,
            'Habis',
            null,
          ],
        ],
      });
      final imp = ExcelImport.read(bytes);
      expect(imp.sheetName, 'Sheet1');
      expect(imp.ignoredColumns, ['Tanggal']);
      expect(imp.needsFallbackEvent, isTrue);
      final repo = await _empty();
      final plan = imp.plan(repo, fallbackEvent: ' Bazaar  Lama ');
      expect(plan.problems, isEmpty);
      expect(plan.newEventNames, ['Bazaar Lama']);
      final o = plan.toAdd.map((r) => r.order).toList();
      expect(o[0].price, 589000);
      expect(o[0].fee, 25000);
      expect(o[0].status, OrderStatus.dibeli);
      expect(o[0].paid, isTrue);
      expect(o[0].wa, '081234567890'); // 0 di depan dipulihkan
      expect(o[1].status, OrderStatus.tersedia);
      expect(o[1].paid, isFalse);
      expect(o[2].status, OrderStatus.kosong);
      await plan.apply(repo);
      expect(repo.events.single.name, 'Bazaar Lama');
      expect(repo.allOrders, hasLength(3));
      expect(repo.customers, hasLength(3));
    });

    test(
      'tanpa nama bazaar dan tanpa bazaar cadangan: baris ditolak',
      () async {
        final bytes = _book({
          'Titipan': [
            ['Pelanggan', 'Nama barang'],
            ['Siti', 'Abaya'],
          ],
        });
        final plan = ExcelImport.read(bytes).plan(await _empty());
        expect(plan.toAdd, isEmpty);
        expect(plan.problems.single.errors, ['Bazaar kosong']);
      },
    );

    test('baris salah ditolak dengan alasan, sisanya tetap masuk', () async {
      final bytes = _book({
        'Titipan': [
          [
            'Bazaar',
            'Pelanggan',
            'Nama barang',
            'Harga',
            'Fee',
            'Status',
            'Sudah bayar',
          ],
          ['B1', 'Siti', 'Abaya', 100000, 5000, 'Ada', 'Belum'],
          ['B1', '', 'Pashmina', 50000, null, null, null],
          ['B1', 'Dewi', '', 'banyak', null, null, null],
          ['B1', 'Rina', 'Cadar', -5, null, null, null],
          [null, null, null, null, null, null, null],
          ['B1', 'Ayu', 'Gamis', null, null, 'Entahlah', 'mungkin'],
          ['B1', 'Lia', 'Hijab', 80000, null, 'Dibeli', 'Belum'],
        ],
      });
      final plan = ExcelImport.read(bytes).plan(await _empty());
      expect(plan.toAdd.map((r) => r.order.name), ['Abaya', 'Gamis', 'Hijab']);
      expect(plan.problems.map((r) => r.line), [3, 4, 5]);
      expect(plan.problems[0].errors, ['Nama pelanggan kosong']);
      expect(plan.problems[1].errors, [
        'Nama barang kosong',
        'Harga "banyak" bukan angka',
      ]);
      expect(plan.problems[2].errors, ['Harga tidak boleh minus']);
      // Peringatan: status asing, sudah bayar asing, Dibeli tanpa bayar/fee.
      final gamis = plan.toAdd[1];
      expect(gamis.order.status, OrderStatus.baru);
      expect(gamis.warnings, hasLength(2));
      final hijab = plan.toAdd[2];
      expect(hijab.order.paid, isTrue);
      expect(hijab.warnings, hasLength(2));
      expect(plan.warned, hasLength(2));
      // Penyimpanan sah menurut aturan aplikasi.
      final repo = await _empty();
      await plan.apply(repo);
      expect(repo.allOrders, hasLength(3));
    });

    test('file baris bermasalah: judul asli + kolom Masalah', () async {
      final bytes = _book({
        'Titipan': [
          ['Bazaar', 'Pelanggan', 'Nama barang', 'Harga'],
          ['B1', '', 'Pashmina', 50000],
        ],
      });
      final plan = ExcelImport.read(bytes).plan(await _empty());
      final back = Excel.decodeBytes(plan.problemsXlsx());
      final rows = back['Titipan'].rows;
      expect(
        [for (final c in rows[0]) c?.value.toString()],
        ['Bazaar', 'Pelanggan', 'Nama barang', 'Harga', 'Masalah'],
      );
      expect(rows[1].last!.value.toString(), 'Nama pelanggan kosong');
      // Bisa dibaca lagi oleh impor.
      expect(ExcelImport.read(plan.problemsXlsx()).rows, hasLength(1));
    });

    test(
      'dua barang persis sama: dua-duanya masuk, impor ulang melewati',
      () async {
        final bytes = _book({
          'Titipan': [
            ['Bazaar', 'Pelanggan', 'Nama barang', 'Ukuran'],
            ['B1', 'Siti', 'Abaya', 'M'],
            ['B1', 'siti', 'abaya ', 'm'],
          ],
        });
        final repo = await _empty();
        final first = ExcelImport.read(bytes).plan(repo);
        expect(first.toAdd, hasLength(2));
        await first.apply(repo);
        final again = ExcelImport.read(bytes).plan(repo);
        expect(again.toAdd, isEmpty);
        expect(again.duplicates, hasLength(2));
        // Satu titipan lagi di file: hanya yang kelebihan yang masuk.
        final more = _book({
          'Titipan': [
            ['Bazaar', 'Pelanggan', 'Nama barang', 'Ukuran'],
            ['B1', 'Siti', 'Abaya', 'M'],
            ['B1', 'Siti', 'Abaya', 'M'],
            ['B1', 'Siti', 'Abaya', 'M'],
          ],
        });
        final plan = ExcelImport.read(more).plan(repo);
        expect(plan.toAdd, hasLength(1));
        expect(plan.duplicates, hasLength(2));
      },
    );

    test(
      'bazaar yang sudah ada dipakai (huruf besar kecil diabaikan)',
      () async {
        final repo = await _sample();
        final name = repo.events.first.name;
        final bytes = _book({
          'Titipan': [
            ['Bazaar', 'Pelanggan', 'Nama barang'],
            [name.toUpperCase(), 'Orang Baru', 'Barang Baru'],
          ],
        });
        final plan = ExcelImport.read(bytes).plan(repo);
        expect(plan.newEventNames, isEmpty);
        final before = repo.events.length;
        await plan.apply(repo);
        expect(repo.events, hasLength(before));
        expect(repo.ordersOf(repo.events.first.id).last.name, 'Barang Baru');
      },
    );
  });

  group('file yang tidak cocok', () {
    test('bukan Excel', () {
      expect(
        () => ExcelImport.read([1, 2, 3, 4]),
        throwsA(
          isA<ExcelImportException>().having(
            (e) => e.problem,
            'problem',
            ExcelProblem.notExcel,
          ),
        ),
      );
    });

    test('Excel tanpa judul kolom yang dikenali', () {
      final bytes = _book({
        'Sheet1': [
          ['A', 'B'],
          [1, 2],
        ],
      });
      expect(
        () => ExcelImport.read(bytes),
        throwsA(
          isA<ExcelImportException>().having(
            (e) => e.problem,
            'problem',
            ExcelProblem.noHeader,
          ),
        ),
      );
    });
  });

  test('parseRupiah', () {
    const ok = {
      '589000': 589000,
      'Rp589.000': 589000,
      'Rp. 589.000': 589000,
      '589,000': 589000,
      '589rb': 589000,
      '589k': 589000,
      '1,5jt': 1500000,
      '2jt': 2000000,
      '0': 0,
    };
    ok.forEach((k, v) => expect(parseRupiah(k), v, reason: k));
    for (final bad in ['', 'abc', '12.34.5', 'rp', '1,5']) {
      expect(parseRupiah(bad), isNull, reason: bad);
    }
  });
}
