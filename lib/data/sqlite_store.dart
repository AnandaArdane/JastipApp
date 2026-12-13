import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../features/orders/order.dart';
import 'jastip_store.dart';

/// Penyimpanan SQLite lokal (sama di Android dan iOS).
class SqliteStore implements JastipStore {
  SqliteStore._(this._db);

  final Database _db;

  static Future<void> _createCosts(Database db) async {
    await db.execute('''
      CREATE TABLE event_costs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        event_id TEXT NOT NULL REFERENCES events(id) ON DELETE CASCADE,
        label TEXT NOT NULL,
        amount INTEGER NOT NULL DEFAULT 0
      )''');
    await db.execute('CREATE INDEX costs_event ON event_costs(event_id)');
  }

  static Future<void> _createPayment(Database db) async {
    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bank TEXT NOT NULL,
        number TEXT NOT NULL,
        holder TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )''');
  }

  static Future<SqliteStore> open() async {
    final db = await openDatabase(
      p.join(await getDatabasesPath(), 'jastip.db'),
      version: 4,
      onUpgrade: (db, from, _) async {
        if (from < 2) await _createCosts(db);
        if (from < 3) {
          await db.execute(
            'ALTER TABLE orders ADD COLUMN info_sent_at INTEGER',
          );
          await _createPayment(db);
        }
        if (from < 4) {
          await db.execute(
            'ALTER TABLE orders ADD COLUMN hidden INTEGER NOT NULL DEFAULT 0',
          );
          // Dibeli selalu didahului transfer: rapikan data lama.
          await db.execute(
            "UPDATE orders SET paid = 1 WHERE status = 'dibeli'",
          );
        }
      },
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE events (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            organizer TEXT NOT NULL DEFAULT '',
            start_date TEXT NOT NULL,
            end_date TEXT NOT NULL,
            venue TEXT NOT NULL DEFAULT '',
            instagram TEXT NOT NULL DEFAULT ''
          )''');
        await db.execute('''
          CREATE TABLE orders (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            event_id TEXT NOT NULL REFERENCES events(id) ON DELETE CASCADE,
            name TEXT NOT NULL,
            brand TEXT NOT NULL,
            size TEXT NOT NULL,
            variant TEXT NOT NULL DEFAULT '',
            price INTEGER NOT NULL DEFAULT 0,
            fee INTEGER NOT NULL DEFAULT 0,
            customer TEXT NOT NULL,
            wa TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL,
            paid INTEGER NOT NULL DEFAULT 0,
            refunded INTEGER NOT NULL DEFAULT 0,
            info_sent_at INTEGER,
            hidden INTEGER NOT NULL DEFAULT 0
          )''');
        await db.execute('CREATE INDEX orders_event ON orders(event_id)');
        await _createCosts(db);
        await _createPayment(db);
      },
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    );
    return SqliteStore._(db);
  }

  @override
  Future<List<JastipEvent>> loadEvents() async {
    final rows = await _db.query('events', orderBy: 'start_date DESC');
    return [
      for (final r in rows)
        JastipEvent(
          id: r['id'] as String,
          name: r['name'] as String,
          organizer: r['organizer'] as String,
          start: DateTime.parse(r['start_date'] as String),
          endDate: DateTime.parse(r['end_date'] as String),
          venue: r['venue'] as String,
          instagram: r['instagram'] as String,
        ),
    ];
  }

  @override
  Future<List<Order>> loadOrders() async {
    final rows = await _db.query('orders', orderBy: 'id');
    return [
      for (final r in rows)
        Order(
          id: r['id'] as int,
          eventId: r['event_id'] as String,
          name: r['name'] as String,
          brand: r['brand'] as String,
          size: r['size'] as String,
          variant: r['variant'] as String,
          price: r['price'] as int,
          fee: r['fee'] as int,
          customer: r['customer'] as String,
          wa: r['wa'] as String,
          status: OrderStatus.values.byName(r['status'] as String),
          paid: (r['paid'] as int) == 1,
          refunded: (r['refunded'] as int) == 1,
          hidden: (r['hidden'] as int) == 1,
          infoSentAt: r['info_sent_at'] == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(r['info_sent_at'] as int),
        ),
    ];
  }

  Map<String, Object?> _orderRow(Order o) => {
    'event_id': o.eventId,
    'name': o.name,
    'brand': o.brand,
    'size': o.size,
    'variant': o.variant,
    'price': o.price,
    'fee': o.fee,
    'customer': o.customer,
    'wa': o.wa,
    'status': o.status.name,
    'paid': o.paid ? 1 : 0,
    'refunded': o.refunded ? 1 : 0,
    'info_sent_at': o.infoSentAt?.millisecondsSinceEpoch,
    'hidden': o.hidden ? 1 : 0,
  };

  @override
  Future<int> saveOrder(Order order) async {
    if (order.id == 0) return _db.insert('orders', _orderRow(order));
    await _db.update(
      'orders',
      _orderRow(order),
      where: 'id = ?',
      whereArgs: [order.id],
    );
    return order.id;
  }

  @override
  Future<void> deleteOrder(int id) =>
      _db.delete('orders', where: 'id = ?', whereArgs: [id]);

  String _d(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<void> saveEvent(JastipEvent e) => _db.insert('events', {
    'id': e.id,
    'name': e.name,
    'organizer': e.organizer,
    'start_date': _d(e.start),
    'end_date': _d(e.end),
    'venue': e.venue,
    'instagram': e.instagram,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> deleteEvent(String id) =>
      _db.delete('events', where: 'id = ?', whereArgs: [id]);

  @override
  Future<List<EventCost>> loadCosts() async {
    final rows = await _db.query('event_costs', orderBy: 'id');
    return [
      for (final r in rows)
        EventCost(
          id: r['id'] as int,
          eventId: r['event_id'] as String,
          label: r['label'] as String,
          amount: r['amount'] as int,
        ),
    ];
  }

  @override
  Future<int> saveCost(EventCost c) async {
    final row = {'event_id': c.eventId, 'label': c.label, 'amount': c.amount};
    if (c.id == 0) return _db.insert('event_costs', row);
    await _db.update('event_costs', row, where: 'id = ?', whereArgs: [c.id]);
    return c.id;
  }

  @override
  Future<void> deleteCost(int id) =>
      _db.delete('event_costs', where: 'id = ?', whereArgs: [id]);

  @override
  Future<List<BankAccount>> loadAccounts() async {
    final rows = await _db.query('accounts', orderBy: 'id');
    return [
      for (final r in rows)
        BankAccount(
          id: r['id'] as int,
          bank: r['bank'] as String,
          number: r['number'] as String,
          holder: r['holder'] as String,
          isDefault: (r['is_default'] as int) == 1,
        ),
    ];
  }

  @override
  Future<int> saveAccount(BankAccount a) async {
    final row = {
      'bank': a.bank,
      'number': a.number,
      'holder': a.holder,
      'is_default': a.isDefault ? 1 : 0,
    };
    if (a.id == 0) return _db.insert('accounts', row);
    await _db.update('accounts', row, where: 'id = ?', whereArgs: [a.id]);
    return a.id;
  }

  @override
  Future<void> deleteAccount(int id) =>
      _db.delete('accounts', where: 'id = ?', whereArgs: [id]);

  @override
  Future<String?> loadSetting(String key) async {
    final rows = await _db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  @override
  Future<void> saveSetting(String key, String value) => _db.insert('settings', {
    'key': key,
    'value': value,
  }, conflictAlgorithm: ConflictAlgorithm.replace);
}
