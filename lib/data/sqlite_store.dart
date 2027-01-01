import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'codec.dart';
import 'jastip_store.dart';

/// Penyimpanan SQLite lokal (sama di Android dan iOS).
class SqliteStore extends RowStore {
  SqliteStore._(this._db, {super.now});

  final Database _db;

  static const _ddl = [
    '''
CREATE TABLE events (
  uid TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  organizer TEXT NOT NULL DEFAULT '',
  start_date TEXT NOT NULL,
  end_date TEXT NOT NULL,
  venue TEXT NOT NULL DEFAULT '',
  instagram TEXT NOT NULL DEFAULT '',
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
)''',
    '''
CREATE TABLE customers (
  uid TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  wa_norm TEXT NOT NULL DEFAULT '',
  wa_raw TEXT NOT NULL DEFAULT '',
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
)''',
    'CREATE INDEX customers_wa ON customers(wa_norm)',
    '''
CREATE TABLE orders (
  uid TEXT PRIMARY KEY,
  event_uid TEXT NOT NULL REFERENCES events(uid),
  customer_uid TEXT NOT NULL DEFAULT '',
  name TEXT NOT NULL,
  brand TEXT NOT NULL,
  size TEXT NOT NULL,
  variant TEXT NOT NULL DEFAULT '',
  note TEXT NOT NULL DEFAULT '',
  price INTEGER NOT NULL DEFAULT 0,
  fee INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL,
  paid INTEGER NOT NULL DEFAULT 0,
  refunded INTEGER NOT NULL DEFAULT 0,
  info_sent_at INTEGER,
  hidden INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
)''',
    'CREATE INDEX orders_event ON orders(event_uid)',
    '''
CREATE TABLE event_costs (
  uid TEXT PRIMARY KEY,
  event_uid TEXT NOT NULL REFERENCES events(uid),
  label TEXT NOT NULL,
  amount INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
)''',
    'CREATE INDEX costs_event ON event_costs(event_uid)',
    '''
CREATE TABLE accounts (
  uid TEXT PRIMARY KEY,
  bank TEXT NOT NULL,
  number TEXT NOT NULL,
  holder TEXT NOT NULL,
  is_default INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER
)''',
    '''
CREATE TABLE settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  updated_at INTEGER NOT NULL
)''',
  ];

  static Future<void> _create(DatabaseExecutor db) async {
    for (final s in _ddl) {
      await db.execute(s);
    }
  }

  /// Hapus semua tabel (urutan anak dulu).
  static Future<void> _dropAll(DatabaseExecutor db) async {
    for (final t in tableNames.reversed) {
      await db.execute('DROP TABLE IF EXISTS $t');
    }
  }

  /// Naikkan skema dari [from] ke [schemaVersion]. Sebelum versi 5 belum ada
  /// pengguna sungguhan, jadi database lama dibuat ulang tanpa memindahkan data.
  /// Perubahan mulai versi 6 ditulis sebagai migrasi biasa di sini.
  static Future<void> migrate(DatabaseExecutor db, int from) async {
    if (from < 5) {
      await _dropAll(db);
      await _create(db);
      return;
    }
    if (from < 6) {
      await db.execute(
        "ALTER TABLE orders ADD COLUMN note TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  /// Buka database di [path]; pakai [factory] lain (mis. ffi) untuk test.
  static Future<SqliteStore> open({
    String? path,
    DatabaseFactory? factory,
    int Function()? now,
  }) async {
    final f = factory ?? databaseFactory;
    final db = await f.openDatabase(
      path ?? p.join(await f.getDatabasesPath(), 'jastip.db'),
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) => _create(db),
        onUpgrade: (db, from, _) => migrate(db, from),
      ),
    );
    return SqliteStore._(db, now: now);
  }

  Future<void> close() => _db.close();

  @override
  Future<List<Map<String, Object?>>> readRows(String table) => _db.query(table);

  @override
  Future<void> writeRow(String table, Map<String, Object?> row) {
    // Upsert (bukan INSERT OR REPLACE) supaya baris yang diubah tidak pindah
    // ke urutan paling akhir.
    final k = keyOf(table);
    final cols = row.keys.toList();
    final sets = [
      for (final c in cols)
        if (c != k) '$c = excluded.$c',
    ].join(', ');
    return _db.execute(
      'INSERT INTO $table (${cols.join(', ')}) '
      'VALUES (${List.filled(cols.length, '?').join(', ')}) '
      'ON CONFLICT($k) DO UPDATE SET $sets',
      [for (final c in cols) row[c]],
    );
  }

  @override
  Future<void> replaceAllRows(TableRows tables) => _db.transaction((txn) async {
    // Anak dulu saat menghapus, induk dulu saat mengisi.
    for (final t in tableNames.reversed) {
      await txn.delete(t);
    }
    for (final t in tableNames) {
      final batch = txn.batch();
      for (final r in tables[t] ?? const <Map<String, Object?>>[]) {
        batch.insert(t, r);
      }
      await batch.commit(noResult: true);
    }
  });
}
