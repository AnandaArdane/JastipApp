import '../features/orders/order.dart';
import '../features/orders/format.dart';
import 'codec.dart';

/// Baris mentah semua tabel (kolom bersnake_case, termasuk yang sudah ditandai
/// hapus). Dipakai cadangan dan impor.
typedef TableRows = Map<String, List<Map<String, Object?>>>;

/// Penyimpanan data. Dipisah dari repository supaya bisa diganti
/// (SQLite di HP, memori di test).
///
/// Semua tabel memakai `uid` (UUID teks) sebagai kunci utama. Menyimpan mengisi
/// `updated_at`; menghapus hanya menandai `deleted_at` (supaya impor dan sinkron
/// tahu barang itu sengaja dihapus).
abstract class JastipStore {
  Future<List<JastipEvent>> loadEvents();
  Future<List<Customer>> loadCustomers();

  /// Pesanan hidup. [Order.customer] dan [Order.wa] belum terisi; repository
  /// mengisinya dari pelanggan.
  Future<List<Order>> loadOrders();

  /// Simpan pesanan; [Order.id] harus sudah terisi.
  Future<void> saveOrder(Order order);
  Future<void> deleteOrder(String id);
  Future<void> saveEvent(JastipEvent event);

  /// Hapus bazaar beserta titipan dan biayanya (ditandai hapus).
  Future<void> deleteEvent(String id);
  Future<void> saveCustomer(Customer customer);

  Future<List<EventCost>> loadCosts();
  Future<void> saveCost(EventCost cost);
  Future<void> deleteCost(String id);

  Future<List<BankAccount>> loadAccounts();
  Future<void> saveAccount(BankAccount account);
  Future<void> deleteAccount(String id);

  /// Pengaturan sederhana (kunci -> teks), mis. catatan di akhir pesan WA.
  Future<String?> loadSetting(String key);
  Future<void> saveSetting(String key, String value);

  /// Semua baris semua tabel, termasuk yang ditandai hapus.
  Future<TableRows> dumpAll();

  /// Ganti seluruh isi database dengan [tables], dalam satu transaksi.
  Future<void> replaceAll(TableRows tables);
}

int _systemNow() => DateTime.now().millisecondsSinceEpoch;

/// Logika tabel yang sama untuk SQLite dan memori; subclass hanya menyediakan
/// tiga operasi baris.
abstract class RowStore implements JastipStore {
  RowStore({int Function()? now}) : now = now ?? _systemNow;

  /// Jam (ms UTC), bisa diganti di test.
  final int Function() now;

  /// Semua baris sebuah tabel, termasuk yang ditandai hapus.
  Future<List<Map<String, Object?>>> readRows(String table);

  /// Tulis (ganti kalau kuncinya sudah ada).
  Future<void> writeRow(String table, Map<String, Object?> row);

  Future<void> replaceAllRows(TableRows tables);

  Future<List<Map<String, Object?>>> _live(String table) async => [
    for (final r in await readRows(table))
      if (r['deleted_at'] == null) r,
  ];

  Future<void> _put(String table, Map<String, Object?> row) =>
      writeRow(table, {...row, 'updated_at': now(), 'deleted_at': null});

  Future<void> _softDelete(String table, bool Function(Map r) match) async {
    for (final r in await readRows(table)) {
      if (r['deleted_at'] == null && match(r)) {
        await writeRow(table, {...r, 'deleted_at': now(), 'updated_at': now()});
      }
    }
  }

  @override
  Future<List<JastipEvent>> loadEvents() async => [
    for (final r in await _live('events')) eventFromRow(r),
  ]..sort((a, b) => b.start.compareTo(a.start));

  @override
  Future<List<Customer>> loadCustomers() async => [
    for (final r in await _live('customers')) customerFromRow(r),
  ];

  @override
  Future<List<Order>> loadOrders() async => [
    for (final r in await _live('orders')) orderFromRow(r),
  ];

  @override
  Future<void> saveOrder(Order order) => _put('orders', orderToRow(order));

  @override
  Future<void> deleteOrder(String id) =>
      _softDelete('orders', (r) => r['uid'] == id);

  @override
  Future<void> saveEvent(JastipEvent event) =>
      _put('events', eventToRow(event));

  @override
  Future<void> deleteEvent(String id) async {
    await _softDelete('orders', (r) => r['event_uid'] == id);
    await _softDelete('event_costs', (r) => r['event_uid'] == id);
    await _softDelete('events', (r) => r['uid'] == id);
  }

  @override
  Future<void> saveCustomer(Customer c) => _put('customers', customerToRow(c));

  @override
  Future<List<EventCost>> loadCosts() async => [
    for (final r in await _live('event_costs')) costFromRow(r),
  ];

  @override
  Future<void> saveCost(EventCost cost) =>
      _put('event_costs', costToRow(cost));

  @override
  Future<void> deleteCost(String id) =>
      _softDelete('event_costs', (r) => r['uid'] == id);

  @override
  Future<List<BankAccount>> loadAccounts() async => [
    for (final r in await _live('accounts')) accountFromRow(r),
  ];

  @override
  Future<void> saveAccount(BankAccount a) => _put('accounts', accountToRow(a));

  @override
  Future<void> deleteAccount(String id) =>
      _softDelete('accounts', (r) => r['uid'] == id);

  @override
  Future<String?> loadSetting(String key) async {
    for (final r in await readRows('settings')) {
      if (r['key'] == key) return r['value'] as String?;
    }
    return null;
  }

  @override
  Future<void> saveSetting(String key, String value) => writeRow('settings', {
    'key': key,
    'value': value,
    'updated_at': now(),
  });

  @override
  Future<TableRows> dumpAll() async => {
    for (final t in tableNames) t: await readRows(t),
  };

  @override
  Future<void> replaceAll(TableRows tables) => replaceAllRows(tables);
}

/// Penyimpanan di memori, untuk test. Pesanan contoh yang belum punya
/// `customerId` otomatis dibuatkan pelanggannya.
class MemoryStore extends RowStore {
  MemoryStore({
    List<JastipEvent> events = const [],
    List<Order> orders = const [],
    List<EventCost> costs = const [],
    List<BankAccount> accounts = const [],
    super.now,
  }) {
    for (final t in tableNames) {
      _t[t] = [];
    }
    final t0 = now();
    Map<String, Object?> stamp(Map<String, Object?> r) => {
      ...r,
      'updated_at': t0,
      'deleted_at': null,
    };
    for (final e in events) {
      _t['events']!.add(stamp(eventToRow(e)));
    }
    final byKey = <String, Customer>{};
    for (final o in orders) {
      var cid = o.customerId;
      if (cid.isEmpty) {
        final wa = waNumber(o.wa);
        final key = wa.isNotEmpty ? wa : 'n:${o.customer.toLowerCase()}';
        final c = byKey.putIfAbsent(
          key,
          () => Customer(
            id: 'c${byKey.length + 1}',
            name: o.customer,
            waNorm: wa,
            waRaw: o.wa,
          ),
        );
        cid = c.id;
      }
      _t['orders']!.add(stamp(orderToRow(o.copyWith(customerId: cid))));
    }
    for (final c in byKey.values) {
      _t['customers']!.add(stamp(customerToRow(c)));
    }
    for (final c in costs) {
      _t['event_costs']!.add(stamp(costToRow(c)));
    }
    for (final a in accounts) {
      _t['accounts']!.add(stamp(accountToRow(a)));
    }
  }

  final Map<String, List<Map<String, Object?>>> _t = {};

  @override
  Future<List<Map<String, Object?>>> readRows(String table) async => [
    for (final r in _t[table]!) {...r},
  ];

  @override
  Future<void> writeRow(String table, Map<String, Object?> row) async {
    final list = _t[table]!;
    final k = keyOf(table);
    final i = list.indexWhere((r) => r[k] == row[k]);
    if (i < 0) {
      list.add({...row});
    } else {
      list[i] = {...row};
    }
  }

  @override
  Future<void> replaceAllRows(TableRows tables) async {
    for (final t in tableNames) {
      _t[t] = [
        for (final r in tables[t] ?? const <Map<String, Object?>>[]) {...r},
      ];
    }
  }
}
