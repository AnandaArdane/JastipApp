import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';

import '../features/report/report_data.dart';
import 'jastip_repository.dart';

/// Satu sheet: baris pertama = judul kolom. Sel berisi teks, angka, atau kosong.
typedef Sheet = List<List<Object?>>;

/// Isi ekspor untuk dibaca (Excel, CSV, Google Sheets). Salinan baca-saja,
/// tidak bisa dipulihkan ke aplikasi.
class ReportSheets {
  ReportSheets(this.sheets);

  /// Nama sheet (urut) -> isinya.
  final Map<String, Sheet> sheets;

  /// Susun dari data aplikasi. [eventIds] kosong = semua bazaar.
  factory ReportSheets.fromRepository(
    JastipRepository repo, {
    Set<String> eventIds = const {},
    bool includeWa = true,
  }) {
    final events = [
      for (final e in repo.events)
        if (eventIds.isEmpty || eventIds.contains(e.id)) e,
    ];
    final titipan = <List<Object?>>[
      [
        'Bazaar',
        'Pelanggan',
        if (includeWa) 'Nomor WA',
        'Brand',
        'Nama barang',
        'Ukuran',
        'Variasi',
        'Harga',
        'Fee',
        'Total',
        'Status',
        'Sudah bayar',
        'Refund terkirim',
        'Catatan',
      ],
    ];
    final bazaar = <List<Object?>>[
      [
        'Bazaar',
        'Penyelenggara',
        'Mulai',
        'Selesai',
        'Lokasi',
        'Jumlah titipan',
        'Total belanja',
        'Fee jastip',
        'Biaya event',
        'Untung bersih',
      ],
    ];
    final biaya = <List<Object?>>[
      ['Bazaar', 'Biaya', 'Jumlah'],
    ];
    final brand = <List<Object?>>[
      ['Bazaar', 'Brand', 'Jumlah barang', 'Total belanja', 'Fee'],
    ];
    final perPelanggan = <String, int>{};
    for (final e in events) {
      final orders = repo.ordersOf(e.id);
      final costs = repo.costsOf(e.id);
      final report = EventReport(orders, costs);
      for (final o in orders) {
        titipan.add([
          e.name,
          o.customer,
          if (includeWa) o.wa,
          o.brand,
          o.name,
          o.size,
          o.variant,
          o.price == 0 ? null : o.price,
          o.fee == 0 ? null : o.fee,
          o.price + o.fee == 0 ? null : o.price + o.fee,
          o.status.label,
          o.paid ? 'Ya' : 'Belum',
          o.refunded ? 'Ya' : '',
          o.note,
        ]);
        perPelanggan.update(o.customerId, (n) => n + 1, ifAbsent: () => 1);
      }
      bazaar.add([
        e.name,
        e.organizer,
        _date(e.start),
        _date(e.end),
        e.venue,
        orders.length,
        report.spend,
        report.fee,
        report.costTotal,
        report.net,
      ]);
      for (final c in costs) {
        biaya.add([e.name, c.label, c.amount]);
      }
      for (final b in report.brands) {
        brand.add([e.name, b.brand, b.count, b.spend, b.fee]);
      }
    }
    final pelanggan = <List<Object?>>[
      ['Nama', if (includeWa) 'Nomor WA', 'Jumlah titipan'],
    ];
    for (final c in repo.customers) {
      final n = perPelanggan[c.id];
      if (n == null) continue;
      pelanggan.add([c.name, if (includeWa) c.waRaw, n]);
    }
    return ReportSheets({
      'Titipan': titipan,
      'Bazaar': bazaar,
      'Biaya': biaya,
      'Rekap brand': brand,
      'Pelanggan': pelanggan,
    });
  }

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// File Excel (.xlsx), satu sheet per tabel. Angka tetap angka supaya bisa
  /// dijumlah; Google Sheets membukanya (atau mengonversinya) apa adanya.
  List<int> toXlsx() {
    final book = Excel.createExcel();
    final first = book.getDefaultSheet();
    var renamed = false;
    for (final e in sheets.entries) {
      if (!renamed && first != null) {
        book.rename(first, e.key);
        renamed = true;
      }
      final sheet = book[e.key];
      for (final row in e.value) {
        sheet.appendRow([for (final v in row) _cell(v)]);
      }
    }
    return book.encode() ?? const [];
  }

  static CellValue? _cell(Object? v) => switch (v) {
    null => null,
    int n => IntCellValue(n),
    double n => DoubleCellValue(n),
    _ => TextCellValue('$v'),
  };

  /// Satu file CSV per sheet, dibungkus zip. UTF-8 dengan BOM supaya Excel
  /// membaca huruf dengan benar.
  List<int> toCsvZip() {
    final zip = Archive();
    for (final e in sheets.entries) {
      final bytes = [0xEF, 0xBB, 0xBF, ...utf8.encode(_csv(e.value))];
      zip.addFile(ArchiveFile('${e.key}.csv', bytes.length, bytes));
    }
    return ZipEncoder().encode(zip) ?? const [];
  }

  static String _csv(Sheet rows) => [
    for (final r in rows) [for (final v in r) _csvCell(v)].join(','),
  ].join('\r\n');

  static String _csvCell(Object? v) {
    final s = v == null ? '' : '$v';
    // Awali dengan tanda kutip tunggal bila terbaca sebagai rumus di Excel.
    final safe = RegExp(r'^[=+\-@]').hasMatch(s) && v is! int ? "'$s" : s;
    return RegExp(r'[",\r\n]').hasMatch(safe)
        ? '"${safe.replaceAll('"', '""')}"'
        : safe;
  }
}
