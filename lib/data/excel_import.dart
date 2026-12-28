import 'package:excel/excel.dart';

import '../features/orders/format.dart';
import '../features/orders/order.dart';
import 'jastip_repository.dart';
import 'uid.dart';

/// Mengapa file Excel tidak bisa dibaca.
enum ExcelProblem {
  /// Bukan file .xlsx (atau rusak).
  notExcel,

  /// Tidak ada sheet dengan judul kolom yang dikenali (minimal "Nama barang").
  noHeader,
}

class ExcelImportException implements Exception {
  ExcelImportException(this.problem);
  final ExcelProblem problem;

  @override
  String toString() => 'ExcelImportException($problem)';
}

/// Kolom yang dikenali. Judul dicocokkan tanpa huruf besar, spasi, dan tanda
/// baca, jadi "Nama barang", "nama_barang", dan "NAMA BARANG" sama.
enum Col {
  bazaar(['bazaar', 'event', 'acara']),
  customer([
    'pelanggan',
    'nama',
    'namapelanggan',
    'customer',
    'pembeli',
    'pemesan',
    'namapemesan',
    'konsumen',
  ]),
  wa([
    'nomorwa',
    'wa',
    'whatsapp',
    'nomorwhatsapp',
    'nomor',
    'nohp',
    'nomorhp',
    'hp',
    'telepon',
    'notelp',
    'kontak',
  ]),
  brand(['brand', 'merek', 'merk']),
  item(['namabarang', 'barang', 'produk', 'namaproduk', 'item']),
  size(['ukuran', 'size']),
  variant(['variasi', 'varian', 'variant', 'warna']),
  price(['harga', 'hargabarang', 'price']),
  fee(['fee', 'feejastip', 'upah', 'ongkos']),
  status(['status']),
  paid(['sudahbayar', 'bayar', 'dibayar', 'lunas', 'transfer']),
  refunded(['refundterkirim', 'refund', 'sudahrefund']),
  note(['catatan', 'note', 'keterangan']);

  const Col(this.names);
  final List<String> names;
}

String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// Satu baris titipan dari Excel, sudah dibaca dan diperiksa.
class ImportRow {
  ImportRow({
    required this.line,
    required this.raw,
    required this.eventName,
    required this.order,
    this.errors = const [],
    this.warnings = const [],
  });

  /// Nomor baris di Excel (judul kolom = baris 1).
  final int line;

  /// Isi sel apa adanya (untuk file "baris bermasalah").
  final List<String> raw;

  /// Nama bazaar dari file; kosong = belum tahu (nanti dipakai bazaar cadangan).
  final String eventName;
  final Order order;

  /// Alasan baris ditolak. Ada isi = tidak diimpor.
  final List<String> errors;

  /// Hal yang dibetulkan otomatis atau patut dicek; baris tetap diimpor.
  final List<String> warnings;

  bool get ok => errors.isEmpty;
}

/// Satu baris biaya bazaar dari sheet "Biaya".
class ImportCostRow {
  ImportCostRow({
    required this.line,
    required this.raw,
    required this.eventName,
    required this.label,
    required this.amount,
    this.errors = const [],
  });

  final int line;
  final List<String> raw;
  final String eventName;
  final String label;
  final int amount;
  final List<String> errors;

  bool get ok => errors.isEmpty;
}

/// Data bazaar dari sheet "Bazaar" (dipakai kalau bazaar itu belum ada).
class _EventInfo {
  _EventInfo(
    this.name, {
    this.organizer = '',
    this.start,
    this.end,
    this.venue = '',
  });
  final String name;
  final String organizer;
  final DateTime? start;
  final DateTime? end;
  final String venue;
}

/// Isi file Excel yang sudah dibaca; belum dibandingkan dengan database.
class ExcelImport {
  ExcelImport._({
    required this.sheetName,
    required this.header,
    required this.rows,
    required this.costs,
    required this.ignoredColumns,
    required this._events,
  });

  /// Sheet yang dibaca untuk titipan.
  final String sheetName;

  /// Judul kolom sheet titipan (untuk file baris bermasalah).
  final List<String> header;
  final List<ImportRow> rows;
  final List<ImportCostRow> costs;

  /// Judul kolom yang tidak dikenali (diabaikan).
  final List<String> ignoredColumns;
  final Map<String, _EventInfo> _events;

  /// Ada baris tanpa nama bazaar (perlu bazaar cadangan)?
  bool get needsFallbackEvent => rows.any((r) => r.ok && r.eventName.isEmpty);

  /// Baca file .xlsx. Melempar [ExcelImportException].
  static ExcelImport read(List<int> bytes) {
    final Excel book;
    try {
      book = Excel.decodeBytes(bytes);
    } catch (_) {
      throw ExcelImportException(ExcelProblem.notExcel);
    }
    final sheets = book.tables;
    if (sheets.isEmpty) throw ExcelImportException(ExcelProblem.notExcel);

    // Sheet titipan: yang bernama "Titipan", kalau tidak ada yang pertama
    // dengan judul kolom yang cocok.
    String? chosen;
    _Header? head;
    final order = [
      ...sheets.keys.where((k) => _norm(k) == 'titipan'),
      ...sheets.keys.where((k) => _norm(k) != 'titipan'),
    ];
    for (final name in order) {
      final h = _findHeader(_grid(sheets[name]!));
      if (h != null) {
        chosen = name;
        head = h;
        break;
      }
    }
    if (chosen == null || head == null) {
      throw ExcelImportException(ExcelProblem.noHeader);
    }

    final grid = _grid(sheets[chosen]!);
    final rows = <ImportRow>[];
    for (var i = head.row + 1; i < grid.length; i++) {
      final cells = grid[i];
      if (cells.every((c) => c.text.isEmpty)) continue;
      rows.add(_parseRow(i + 1, cells, head));
    }

    final events = <String, _EventInfo>{};
    final costs = <ImportCostRow>[];
    for (final name in sheets.keys) {
      if (name == chosen) continue;
      final n = _norm(name);
      if (n == 'bazaar') _readEvents(_grid(sheets[name]!), events);
      if (n == 'biaya') _readCosts(_grid(sheets[name]!), costs);
    }

    return ExcelImport._(
      sheetName: chosen,
      header: head.titles,
      rows: rows,
      costs: costs,
      ignoredColumns: head.ignored,
      events: events,
    );
  }

  /// Bandingkan dengan isi aplikasi dan susun rencana impor. Tidak mengubah data.
  /// [fallbackEvent] = nama bazaar untuk baris yang tidak punya bazaar.
  ImportPlan plan(JastipRepository repo, {String fallbackEvent = ''}) {
    final fallback = cleanName(fallbackEvent);
    String eventOf(String name) => name.isEmpty ? fallback : name;

    // Bazaar yang sudah ada, menurut nama.
    final existing = <String, JastipEvent>{
      for (final e in repo.events) _evKey(e.name): e,
    };

    // Banyaknya titipan serupa yang sudah ada, per bazaar.
    final have = <String, int>{};
    for (final o in repo.allOrders) {
      final e = repo.eventById(o.eventId);
      if (e == null) continue;
      have.update(_orderKey(e.name, o), (n) => n + 1, ifAbsent: () => 1);
    }

    final toAdd = <ImportRow>[];
    final dupes = <ImportRow>[];
    final bad = <ImportRow>[];
    final newEvents = <String, _EventInfo>{};

    for (final r in rows) {
      if (!r.ok) {
        bad.add(r);
        continue;
      }
      final ev = eventOf(r.eventName);
      if (ev.isEmpty) {
        bad.add(
          ImportRow(
            line: r.line,
            raw: r.raw,
            eventName: r.eventName,
            order: r.order,
            errors: [...r.errors, 'Bazaar kosong'],
            warnings: r.warnings,
          ),
        );
        continue;
      }
      // Kembar dengan yang sudah ada (atau yang lebih dulu di file): dilewati,
      // tapi dua barang yang memang sama persis tetap masuk dua-duanya kalau
      // di aplikasi baru ada satu.
      final key = _orderKey(ev, r.order);
      final n = have[key] ?? 0;
      if (n > 0) {
        have[key] = n - 1;
        dupes.add(r);
        continue;
      }
      toAdd.add(r);
      if (!existing.containsKey(_evKey(ev))) {
        newEvents.putIfAbsent(
          _evKey(ev),
          () => _events[_evKey(ev)] ?? _EventInfo(ev),
        );
      }
    }

    // Biaya: kembar = bazaar, nama biaya, dan jumlah sama.
    final haveCost = <String, int>{};
    for (final e in repo.events) {
      for (final c in repo.costsOf(e.id)) {
        haveCost.update(
          _costKey(e.name, c.label, c.amount),
          (n) => n + 1,
          ifAbsent: () => 1,
        );
      }
    }
    final costAdd = <ImportCostRow>[];
    var costDupes = 0;
    final costBad = <ImportCostRow>[];
    for (final c in costs) {
      if (!c.ok) {
        costBad.add(c);
        continue;
      }
      final ev = eventOf(c.eventName);
      if (ev.isEmpty) {
        costBad.add(
          ImportCostRow(
            line: c.line,
            raw: c.raw,
            eventName: c.eventName,
            label: c.label,
            amount: c.amount,
            errors: const ['Bazaar kosong'],
          ),
        );
        continue;
      }
      final key = _costKey(ev, c.label, c.amount);
      final n = haveCost[key] ?? 0;
      if (n > 0) {
        haveCost[key] = n - 1;
        costDupes++;
        continue;
      }
      costAdd.add(c);
      if (!existing.containsKey(_evKey(ev))) {
        newEvents.putIfAbsent(
          _evKey(ev),
          () => _events[_evKey(ev)] ?? _EventInfo(ev),
        );
      }
    }

    return ImportPlan._(
      source: this,
      fallbackEvent: fallback,
      toAdd: toAdd,
      duplicates: dupes,
      problems: bad,
      costsToAdd: costAdd,
      costDuplicates: costDupes,
      costProblems: costBad,
      newEvents: newEvents,
      existing: existing,
    );
  }

  static String _evKey(String name) => cleanName(name).toLowerCase();

  static String _orderKey(String event, Order o) {
    final who = waNumber(o.wa).isNotEmpty
        ? waNumber(o.wa)
        : cleanName(o.customer).toLowerCase();
    return [
      _evKey(event),
      who,
      for (final s in [o.brand, o.name, o.size, o.variant])
        cleanName(s).toLowerCase(),
    ].join('|');
  }

  static String _costKey(String event, String label, int amount) =>
      '${_evKey(event)}|${cleanName(label).toLowerCase()}|$amount';

  // ---- membaca sel ----

  static List<List<_Cell>> _grid(Sheet sheet) => [
    for (final row in sheet.rows) [for (final d in row) _Cell.of(d?.value)],
  ];

  static _Header? _findHeader(List<List<_Cell>> grid) {
    final limit = grid.length < 10 ? grid.length : 10;
    for (var i = 0; i < limit; i++) {
      final map = <Col, int>{};
      final ignored = <String>[];
      final titles = <String>[];
      for (var c = 0; c < grid[i].length; c++) {
        final t = grid[i][c].text;
        titles.add(t);
        if (t.isEmpty) continue;
        final n = _norm(t);
        Col? hit;
        for (final col in Col.values) {
          if (col.names.contains(n)) hit = col;
        }
        if (hit == null || map.containsKey(hit)) {
          if (n != 'total') ignored.add(t);
        } else {
          map[hit] = c;
        }
      }
      // Cukup kalau ada nama barang dan pelanggan.
      if (map.containsKey(Col.item) && map.containsKey(Col.customer)) {
        return _Header(i, map, titles, ignored);
      }
    }
    return null;
  }

  static ImportRow _parseRow(int line, List<_Cell> cells, _Header h) {
    _Cell at(Col c) {
      final i = h.cols[c];
      return i == null || i >= cells.length ? _Cell.empty : cells[i];
    }

    final errors = <String>[];
    final warnings = <String>[];

    final name = cleanName(at(Col.item).text);
    final customer = cleanName(at(Col.customer).text);
    if (name.isEmpty) errors.add('Nama barang kosong');
    if (customer.isEmpty) errors.add('Nama pelanggan kosong');

    var wa = at(Col.wa).text.trim();
    // Excel menyimpan nomor sebagai angka dan membuang 0 di depan.
    if (at(Col.wa).numeric && RegExp(r'^8\d{7,}$').hasMatch(wa)) wa = '0$wa';
    final digits = wa.replaceAll(RegExp(r'\D'), '');
    if (wa.isNotEmpty && digits.length < 8) {
      warnings.add('Nomor WA "$wa" terlalu pendek');
    }

    int money(Col col, String label) {
      final c = at(col);
      if (c.text.isEmpty) return 0;
      final v = c.numeric ? c.number : parseRupiah(c.text);
      if (v == null) {
        errors.add('$label "${c.text}" bukan angka');
        return 0;
      }
      if (v < 0) {
        errors.add('$label tidak boleh minus');
        return 0;
      }
      return v;
    }

    final price = money(Col.price, 'Harga');
    final fee = money(Col.fee, 'Fee');

    var status = OrderStatus.baru;
    final st = at(Col.status).text;
    if (st.isNotEmpty) {
      final s = _status(st);
      if (s == null) {
        warnings.add('Status "$st" tidak dikenal, dipakai Belum dicek');
      } else {
        status = s;
      }
    }

    var paid = false;
    final pd = at(Col.paid).text;
    if (pd.isNotEmpty) {
      final b = _yesNo(pd);
      if (b == null) {
        warnings.add(
          '"$pd" di kolom Sudah bayar tidak dikenal, dianggap belum',
        );
      } else {
        paid = b;
      }
    }
    var refunded = false;
    final rf = at(Col.refunded).text;
    if (rf.isNotEmpty) refunded = _yesNo(rf) ?? false;

    // Aturan aplikasi: Dibeli berarti pelanggan sudah transfer.
    if (status == OrderStatus.dibeli && !paid) {
      paid = true;
      warnings.add('Status Dibeli, jadi ditandai sudah bayar');
    }
    if (status == OrderStatus.dibeli && (price <= 0 || fee <= 0)) {
      warnings.add('Dibeli tapi harga atau fee belum terisi');
    }

    return ImportRow(
      line: line,
      raw: [
        for (var i = 0; i < h.titles.length; i++)
          i < cells.length ? cells[i].text : '',
      ],
      eventName: cleanName(at(Col.bazaar).text),
      order: Order(
        name: name,
        brand: cleanName(at(Col.brand).text),
        size: cleanName(at(Col.size).text),
        variant: cleanName(at(Col.variant).text),
        note: at(Col.note).text.trim(),
        price: price,
        fee: fee,
        customer: customer,
        wa: wa,
        status: status,
        paid: paid,
        refunded: refunded,
      ),
      errors: errors,
      warnings: warnings,
    );
  }

  static OrderStatus? _status(String raw) {
    switch (_norm(raw)) {
      case 'baru':
      case 'belumdicek':
      case 'belum':
        return OrderStatus.baru;
      case 'ada':
      case 'tersedia':
      case 'adabarang':
        return OrderStatus.tersedia;
      case 'dibeli':
      case 'sudahdibeli':
      case 'beli':
        return OrderStatus.dibeli;
      case 'kosong':
      case 'habis':
      case 'tidakada':
        return OrderStatus.kosong;
      case 'batal':
      case 'dibatalkan':
      case 'tidakjadi':
        return OrderStatus.batal;
    }
    return null;
  }

  static bool? _yesNo(String raw) {
    switch (_norm(raw)) {
      case 'ya':
      case 'y':
      case 'sudah':
      case 'lunas':
      case 'true':
      case '1':
      case 'x':
      case 'yes':
      case 'ok':
        return true;
      case 'belum':
      case 'tidak':
      case 'no':
      case 'n':
      case 'false':
      case '0':
        return false;
    }
    return null;
  }

  static void _readEvents(List<List<_Cell>> grid, Map<String, _EventInfo> out) {
    final h = _simpleHeader(grid, {
      'bazaar': ['bazaar', 'event', 'acara', 'nama'],
      'org': ['penyelenggara', 'organizer'],
      'start': ['mulai', 'tanggalmulai'],
      'end': ['selesai', 'tanggalselesai'],
      'venue': ['lokasi', 'tempat'],
    });
    if (h == null || !h.cols.containsKey('bazaar')) return;
    for (var i = h.row + 1; i < grid.length; i++) {
      String at(String k) {
        final c = h.cols[k];
        return c == null || c >= grid[i].length ? '' : grid[i][c].text;
      }

      final name = cleanName(at('bazaar'));
      if (name.isEmpty) continue;
      out[_evKey(name)] = _EventInfo(
        name,
        organizer: cleanName(at('org')),
        start: _date(at('start')),
        end: _date(at('end')),
        venue: cleanName(at('venue')),
      );
    }
  }

  static void _readCosts(List<List<_Cell>> grid, List<ImportCostRow> out) {
    final h = _simpleHeader(grid, {
      'bazaar': ['bazaar', 'event', 'acara'],
      'label': ['biaya', 'keterangan', 'nama'],
      'amount': ['jumlah', 'nominal', 'harga'],
    });
    if (h == null ||
        !h.cols.containsKey('label') ||
        !h.cols.containsKey('amount')) {
      return;
    }
    for (var i = h.row + 1; i < grid.length; i++) {
      _Cell at(String k) {
        final c = h.cols[k];
        return c == null || c >= grid[i].length ? _Cell.empty : grid[i][c];
      }

      if (grid[i].every((c) => c.text.isEmpty)) continue;
      final errors = <String>[];
      final label = cleanName(at('label').text);
      if (label.isEmpty) errors.add('Nama biaya kosong');
      final a = at('amount');
      final v = a.text.isEmpty
          ? null
          : (a.numeric ? a.number : parseRupiah(a.text));
      if (v == null) {
        errors.add(
          a.text.isEmpty ? 'Jumlah kosong' : 'Jumlah "${a.text}" bukan angka',
        );
      } else if (v < 0) {
        errors.add('Jumlah tidak boleh minus');
      }
      out.add(
        ImportCostRow(
          line: i + 1,
          raw: [for (final c in grid[i]) c.text],
          eventName: cleanName(at('bazaar').text),
          label: label,
          amount: v ?? 0,
          errors: errors,
        ),
      );
    }
  }

  static _SimpleHeader? _simpleHeader(
    List<List<_Cell>> grid,
    Map<String, List<String>> names,
  ) {
    final limit = grid.length < 10 ? grid.length : 10;
    for (var i = 0; i < limit; i++) {
      final cols = <String, int>{};
      for (var c = 0; c < grid[i].length; c++) {
        final n = _norm(grid[i][c].text);
        for (final e in names.entries) {
          if (!cols.containsKey(e.key) && e.value.contains(n)) cols[e.key] = c;
        }
      }
      if (cols.length >= 2) return _SimpleHeader(i, cols);
    }
    return null;
  }

  static DateTime? _date(String s) {
    final t = s.trim();
    if (t.isEmpty) return null;
    final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(t);
    if (iso != null) {
      return _ymd(iso.group(1)!, iso.group(2)!, iso.group(3)!);
    }
    final dmy = RegExp(r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4})$')
        .firstMatch(t);
    if (dmy != null) return _ymd(dmy.group(3)!, dmy.group(2)!, dmy.group(1)!);
    return null;
  }

  static DateTime? _ymd(String y, String m, String d) {
    final yy = int.parse(y), mm = int.parse(m), dd = int.parse(d);
    if (mm < 1 || mm > 12 || dd < 1 || dd > 31) return null;
    return DateTime(yy, mm, dd);
  }
}

class _Header {
  _Header(this.row, this.cols, this.titles, this.ignored);
  final int row;
  final Map<Col, int> cols;
  final List<String> titles;
  final List<String> ignored;
}

class _SimpleHeader {
  _SimpleHeader(this.row, this.cols);
  final int row;
  final Map<String, int> cols;
}

/// Isi satu sel Excel: teks tampilan, dan angkanya kalau sel berupa angka.
class _Cell {
  const _Cell(this.text, {this.number, this.isDate = false});
  static const empty = _Cell('');

  factory _Cell.of(CellValue? v) => switch (v) {
    null => empty,
    TextCellValue t => _Cell(t.value.toString().trim()),
    IntCellValue n => _Cell('${n.value}', number: n.value),
    DoubleCellValue n => _Cell(
      n.value == n.value.roundToDouble() ? '${n.value.round()}' : '${n.value}',
      number: n.value.round(),
    ),
    DateCellValue d => _Cell(
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      isDate: true,
    ),
    DateTimeCellValue d => _Cell(
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      isDate: true,
    ),
    BoolCellValue b => _Cell(b.value ? 'Ya' : 'Tidak'),
    _ => _Cell('$v'.trim()),
  };

  final String text;
  final int? number;
  final bool isDate;
  bool get numeric => number != null;
}

/// Baca nominal rupiah dari teks: "589000", "Rp589.000", "589,000", "589rb",
/// "589k", "1,5jt". Null kalau bukan angka.
int? parseRupiah(String raw) {
  var s = raw.toLowerCase().replaceAll(RegExp(r'\s'), '');
  s = s.replaceAll(RegExp(r'^rp\.?'), '');
  if (s.isEmpty) return null;
  var mult = 1;
  final unit = RegExp(r'(rb|ribu|k|jt|juta)$').firstMatch(s);
  if (unit != null) {
    mult = (unit.group(1) == 'jt' || unit.group(1) == 'juta') ? 1000000 : 1000;
    s = s.substring(0, unit.start);
  }
  if (s.isEmpty) return null;
  if (mult > 1) {
    // "1,5" atau "1.5" = satu setengah.
    final dec = RegExp(r'^(\d+)[.,](\d{1,2})$').firstMatch(s);
    if (dec != null) {
      return (double.parse('${dec.group(1)}.${dec.group(2)}') * mult).round();
    }
  }
  // Pemisah ribuan: titik atau koma diikuti tepat tiga angka.
  if (!RegExp(r'^\d{1,3}([.,]\d{3})*$|^\d+$').hasMatch(s)) return null;
  final n = int.tryParse(s.replaceAll(RegExp(r'[.,]'), ''));
  return n == null ? null : n * mult;
}

/// Rencana impor: apa yang akan ditambah, dilewati, atau ditolak.
class ImportPlan {
  ImportPlan._({
    required this.source,
    required this.fallbackEvent,
    required this.toAdd,
    required this.duplicates,
    required this.problems,
    required this.costsToAdd,
    required this.costDuplicates,
    required this.costProblems,
    required this._newEvents,
    required this._existing,
  });

  final ExcelImport source;
  final String fallbackEvent;

  /// Titipan yang akan ditambahkan.
  final List<ImportRow> toAdd;

  /// Sudah ada di aplikasi, dilewati.
  final List<ImportRow> duplicates;

  /// Ditolak karena ada kesalahan; tidak diimpor.
  final List<ImportRow> problems;
  final List<ImportCostRow> costsToAdd;
  final int costDuplicates;
  final List<ImportCostRow> costProblems;
  final Map<String, _EventInfo> _newEvents;
  final Map<String, JastipEvent> _existing;

  /// Nama bazaar yang belum ada dan akan dibuat.
  List<String> get newEventNames => [for (final e in _newEvents.values) e.name];

  /// Baris yang dibetulkan otomatis atau patut dicek.
  List<ImportRow> get warned => [
    for (final r in toAdd)
      if (r.warnings.isNotEmpty) r,
  ];

  bool get hasWork => toAdd.isNotEmpty || costsToAdd.isNotEmpty;

  /// File .xlsx berisi baris yang ditolak, dengan kolom "Masalah" di ujung.
  /// Setelah dibetulkan, bisa diimpor lagi.
  List<int> problemsXlsx() {
    final book = Excel.createExcel();
    final first = book.getDefaultSheet();
    if (first != null) book.rename(first, 'Titipan');
    final sheet = book['Titipan'];
    sheet.appendRow([
      for (final t in source.header) TextCellValue(t),
      TextCellValue('Masalah'),
    ]);
    for (final r in problems) {
      sheet.appendRow([
        for (final v in r.raw) TextCellValue(v),
        TextCellValue(r.errors.join('; ')),
      ]);
    }
    return book.encode() ?? const [];
  }

  /// Simpan ke database lewat [repo]. Bazaar baru dibuat dulu.
  Future<ImportResult> apply(JastipRepository repo) async {
    final ids = <String, String>{
      for (final e in _existing.entries) e.key: e.value.id,
    };
    var newEvents = 0;
    final today = DateTime.now();
    for (final e in _newEvents.entries) {
      final info = e.value;
      final start = info.start ?? DateTime(today.year, today.month, today.day);
      final id = newUid();
      await repo.saveEvent(
        JastipEvent(
          id: id,
          name: info.name,
          organizer: info.organizer,
          start: start,
          endDate: info.end != null && !info.end!.isBefore(start)
              ? info.end
              : null,
          venue: info.venue,
        ),
      );
      ids[e.key] = id;
      newEvents++;
    }
    String eventId(String name) =>
        ids[ExcelImport._evKey(name.isEmpty ? fallbackEvent : name)]!;

    for (final r in toAdd) {
      await repo.saveOrder(r.order.copyWith(eventId: eventId(r.eventName)));
    }
    for (final c in costsToAdd) {
      await repo.saveCost(
        EventCost(
          eventId: eventId(c.eventName),
          label: c.label,
          amount: c.amount,
        ),
      );
    }
    return ImportResult(
      orders: toAdd.length,
      events: newEvents,
      costs: costsToAdd.length,
      skipped: duplicates.length + costDuplicates,
      rejected: problems.length + costProblems.length,
    );
  }
}

class ImportResult {
  const ImportResult({
    required this.orders,
    required this.events,
    required this.costs,
    required this.skipped,
    required this.rejected,
  });
  final int orders;
  final int events;
  final int costs;
  final int skipped;
  final int rejected;
}
