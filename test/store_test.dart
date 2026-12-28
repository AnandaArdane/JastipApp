import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/data/sqlite_store.dart';
import 'package:jastip_app/features/orders/format.dart';
import 'package:jastip_app/features/orders/order.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'sample_data.dart';

void main() {
  sqfliteFfiInit();

  test('nomor WA diseragamkan', () {
    for (final raw in [
      '0812-3456-7890',
      '+62 812 3456 7890',
      '62812 3456 7890',
      '(0812) 3456 7890',
      '6281234567890',
      '+620812 3456 7890',
      '812 3456 7890',
    ]) {
      expect(waNumber(raw), '6281234567890', reason: raw);
    }
    expect(waNumber(''), '');
    expect(waNumber('abc'), '');
  });

  test('nama dirapikan', () {
    expect(cleanName('  Siti   Aisyah '), 'Siti Aisyah');
  });

  group('pelanggan', () {
    late JastipRepository repo;
    setUp(() async {
      repo = JastipRepository(MemoryStore(events: sampleEvents));
      await repo.load();
    });

    Order o(String name, String wa) => Order(
      eventId: 'e1',
      name: 'Abaya',
      brand: 'Azane',
      size: 'M',
      customer: name,
      wa: wa,
    );

    test('satu nomor beda format = satu pelanggan', () async {
      final a = await repo.saveOrder(o('Siti', '0812 3456 7890'));
      final b = await repo.saveOrder(o('Siti A.', '+62 812-3456-7890'));
      expect(repo.customers, hasLength(1));
      expect(b.customerId, a.customerId);
      expect(b.customer, 'Siti'); // nama pelanggan satu sumber
      expect(repo.customers.single.waNorm, '6281234567890');
    });

    test('tanpa nomor: dicocokkan lewat nama, tanpa beda huruf', () async {
      await repo.saveOrder(o('Dewi', ''));
      await repo.saveOrder(o(' dewi ', ''));
      await repo.saveOrder(o('Rina', ''));
      expect(repo.customers, hasLength(2));
    });

    test('ganti nama pelanggan mengubah semua titipannya', () async {
      final a = await repo.saveOrder(o('Siti', '0812'));
      await repo.saveOrder(o('Siti', '0812'));
      await repo.renameCustomer(a.customerId, 'Siti Aisyah');
      expect(repo.allOrders.map((x) => x.customer).toSet(), {'Siti Aisyah'});
    });
  });

  group('SQLite', () {
    late SqliteStore s;
    var t = 100;
    setUp(() async {
      s = await SqliteStore.open(
        path: inMemoryDatabasePath,
        factory: databaseFactoryFfi,
        now: () => ++t,
      );
    });
    tearDown(() => s.close());

    test('simpan, muat, hapus = tanda hapus, urutan tetap', () async {
      await s.saveEvent(sampleEvents.single);
      await s.saveCustomer(
        const Customer(id: 'c1', name: 'Siti', waNorm: '62812'),
      );
      Order ord(String id) => Order(
        id: id,
        eventId: 'e1',
        customerId: 'c1',
        name: 'Abaya $id',
        brand: 'Azane',
        size: 'M',
        customer: '',
      );
      await s.saveOrder(ord('a'));
      await s.saveOrder(ord('b'));
      await s.saveOrder(ord('a').copyWith(variant: 'Hitam'));
      var rows = await s.loadOrders();
      expect(rows.map((r) => r.id), [
        'a',
        'b',
      ]); // ubah tidak memindahkan urutan
      expect(rows.first.variant, 'Hitam');
      await s.deleteOrder('a');
      expect((await s.loadOrders()).map((r) => r.id), ['b']);
      final dump = await s.dumpAll();
      final a = dump['orders']!.firstWhere((r) => r['uid'] == 'a');
      expect(a['deleted_at'], isNotNull); // masih ada sebagai tanda hapus
      expect(a['updated_at'], isNotNull);
    });

    test('hapus bazaar ikut menandai titipan dan biayanya', () async {
      await s.saveEvent(sampleEvents.single);
      await s.saveCost(
        const EventCost(id: 'k', eventId: 'e1', label: 'Tiket', amount: 1),
      );
      await s.saveOrder(
        const Order(
          id: 'a',
          eventId: 'e1',
          name: 'x',
          brand: 'b',
          size: 'M',
          customer: '',
        ),
      );
      await s.deleteEvent('e1');
      expect(await s.loadEvents(), isEmpty);
      expect(await s.loadOrders(), isEmpty);
      expect(await s.loadCosts(), isEmpty);
    });

    test('replaceAll mengganti semua dalam satu transaksi', () async {
      await s.saveEvent(sampleEvents.single);
      final good = await s.dumpAll();
      await s.saveSetting('payment_note', 'x');
      final bad = {
        ...good,
        // Titipan tanpa bazaar melanggar relasi: seluruh penggantian batal.
        'orders': [
          {
            'uid': 'z',
            'event_uid': 'tidak-ada',
            'customer_uid': '',
            'name': 'x',
            'brand': 'b',
            'size': 'M',
            'status': 'baru',
            'updated_at': 1,
            'deleted_at': null,
          },
        ],
      };
      await expectLater(s.replaceAll(bad), throwsA(anything));
      expect(await s.loadEvents(), hasLength(1));
      expect(await s.loadSetting('payment_note'), 'x');
    });

    test('database lama (versi 4) dibuat ulang di skema 5', () async {
      final dir = await databaseFactoryFfi.getDatabasesPath();
      final path = '$dir/jastip_migrasi_test.db';
      await databaseFactoryFfi.deleteDatabase(path);
      final old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: (db, _) => db.execute(
            'CREATE TABLE orders (id INTEGER PRIMARY KEY, name TEXT)',
          ),
        ),
      );
      await old.close();
      final n = await SqliteStore.open(path: path, factory: databaseFactoryFfi);
      await n.saveEvent(sampleEvents.single);
      expect(await n.loadEvents(), hasLength(1));
      expect(await n.loadOrders(), isEmpty);
      await n.close();
      await databaseFactoryFfi.deleteDatabase(path);
    });

    test('migrasi v5 ke v6: kolom catatan ditambah, data lama utuh', () async {
      final dir = await databaseFactoryFfi.getDatabasesPath();
      final path = '$dir/jastip_migrasi_v5_test.db';
      await databaseFactoryFfi.deleteDatabase(path);
      // Buat database terbaru, lalu mundurkan ke bentuk v5 (tanpa note).
      final first = await SqliteStore.open(
        path: path,
        factory: databaseFactoryFfi,
      );
      await first.saveEvent(sampleEvents.single);
      await first.saveCustomer(
        const Customer(id: 'c1', name: 'Siti', waNorm: '62812'),
      );
      await first.saveOrder(
        const Order(
          id: 'a',
          eventId: 'e1',
          customerId: 'c1',
          name: 'Abaya a',
          brand: 'Azane',
          size: 'M',
          variant: 'Hitam',
          customer: '',
        ),
      );
      await first.close();
      final raw = await databaseFactoryFfi.openDatabase(path);
      await raw.execute('ALTER TABLE orders DROP COLUMN note');
      await raw.execute('PRAGMA user_version = 5');
      await raw.close();

      final n = await SqliteStore.open(path: path, factory: databaseFactoryFfi);
      var o = (await n.loadOrders()).single;
      expect(o.variant, 'Hitam');
      expect(o.note, '');
      await n.saveOrder(o.copyWith(note: 'Kalau habis, ganti warna lain'));
      o = (await n.loadOrders()).single;
      expect(o.note, 'Kalau habis, ganti warna lain');
      await n.close();
      await databaseFactoryFfi.deleteDatabase(path);
    });

    test('cadangan dari SQLite bisa dipulihkan ke SQLite lain', () async {
      await s.saveEvent(sampleEvents.single);
      await s.saveCustomer(
        const Customer(id: 'c1', name: 'Siti', waNorm: '62812'),
      );
      await s.saveOrder(
        const Order(
          id: 'a',
          eventId: 'e1',
          customerId: 'c1',
          name: 'x',
          brand: 'b',
          size: 'M',
          customer: '',
        ),
      );
      final other = await SqliteStore.open(
        path: inMemoryDatabasePath,
        factory: databaseFactoryFfi,
      );
      await other.replaceAll(await s.dumpAll());
      expect((await other.loadOrders()).single.id, 'a');
      expect((await other.loadCustomers()).single.waNorm, '62812');
      await other.close();
    });
  });
}
