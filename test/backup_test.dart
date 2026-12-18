import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/data/backup_merge.dart';
import 'package:jastip_app/data/backup_service.dart';
import 'package:jastip_app/data/codec.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/features/orders/order.dart';

import 'sample_data.dart';

BackupService _svc(JastipStore s, {int Function()? now, Directory? dir}) =>
    BackupService(s, kdfIterations: 1000, now: now, snapshotDir: dir);

Future<MemoryStore> _seeded({int Function()? now}) async {
  final s = MemoryStore(
    events: sampleEvents,
    // Dibeli selalu sudah transfer (data contoh lama ada yang belum).
    orders: [
      for (final o in sampleOrders)
        o.status == OrderStatus.dibeli ? o.copyWith(paid: true) : o,
    ],
    accounts: const [
      BankAccount(id: 'a1', bank: 'BCA', number: '123', holder: 'Nan'),
    ],
    costs: const [
      EventCost(id: 'k1', eventId: 'e1', label: 'Tiket', amount: 50000),
    ],
    now: now,
  );
  await s.saveSetting('payment_note', 'Terima kasih');
  return s;
}

/// Isi database tanpa pengaturan milik HP, urut kunci, supaya bisa dibandingkan.
Future<Map<String, List<Map<String, Object?>>>> _norm(JastipStore s) async {
  final d = await s.dumpAll();
  return {
    for (final e in d.entries)
      e.key: [
        for (final r in e.value)
          if (e.key != 'settings' || !localOnlySetting(r['key'] as String)) r,
      ]..sort((a, b) => '${a[keyOf(e.key)]}'.compareTo('${b[keyOf(e.key)]}')),
  };
}

void main() {
  group('file cadangan', () {
    test('ekspor lalu pulihkan ke HP kosong: isi identik', () async {
      final a = await _seeded();
      final bytes = await _svc(a).create();
      final b = MemoryStore();
      final svc = _svc(b);
      final p = await svc.read(bytes);
      expect(p.schemaVersion, schemaVersion);
      expect(p.counts['orders'], 10);
      await svc.restore(p, RestoreMode.ganti);
      expect(jsonEncode(await _norm(b)), jsonEncode(await _norm(a)));
      // Dan aplikasi bisa memuatnya.
      final repo = JastipRepository(b);
      await repo.load();
      expect(repo.allOrders, hasLength(10));
      expect(repo.allOrders.first.customer, isNotEmpty);
      expect(repo.accounts.single.number, '123');
      expect(repo.paymentNote, 'Terima kasih');
    });

    test('file tidak memuat pengaturan milik HP (device_id, last_*)', () async {
      final a = await _seeded();
      final p = await _svc(a).read(await _svc(a).create());
      final keys = [for (final r in p.tables['settings']!) r['key']];
      expect(keys, ['payment_note']);
    });

    test('dikunci kata sandi: perlu sandi, sandi salah, sandi benar', () async {
      final a = await _seeded();
      final svc = _svc(a);
      final bytes = await svc.create(password: 'rahasia');
      expect(BackupService.isEncrypted(bytes), isTrue);
      expect(
        utf8.decode(bytes, allowMalformed: true),
        isNot(contains('Abaya')),
      );
      await expectLater(
        svc.read(bytes),
        throwsA(
          isA<BackupException>().having(
            (e) => e.problem,
            'problem',
            BackupProblem.needsPassword,
          ),
        ),
      );
      await expectLater(
        svc.read(bytes, password: 'salah'),
        throwsA(
          isA<BackupException>().having(
            (e) => e.problem,
            'problem',
            BackupProblem.wrongPassword,
          ),
        ),
      );
      final p = await svc.read(bytes, password: 'rahasia');
      expect(p.encrypted, isTrue);
      expect(p.counts['orders'], 10);
    });

    test('bukan cadangan, rusak, dan versi lebih baru ditolak', () async {
      final svc = _svc(MemoryStore());
      Future<BackupProblem> problem(List<int> b) async {
        try {
          await svc.read(b);
        } on BackupException catch (e) {
          return e.problem;
        }
        fail('seharusnya ditolak');
      }

      expect(await problem(utf8.encode('halo')), BackupProblem.notBackup);
      expect(
        await problem(gzip.encode(utf8.encode('{"format":"lain"}'))),
        BackupProblem.notBackup,
      );
      final newer = {
        'format': backupFormat,
        'schema_version': schemaVersion + 1,
      };
      expect(
        await problem(gzip.encode(utf8.encode(jsonEncode(newer)))),
        BackupProblem.newer,
      );
      // Jumlah baris tidak cocok = terpotong atau diubah.
      final a = await _seeded();
      final doc = jsonDecode(
        utf8.decode(gzip.decode(await _svc(a).create())),
      ) as Map<String, Object?>;
      (doc['counts'] as Map)['orders'] = 99;
      expect(
        await problem(gzip.encode(utf8.encode(jsonEncode(doc)))),
        BackupProblem.corrupt,
      );
      // Terpotong di tengah.
      final good = await _svc(a).create();
      expect(await problem(good.sublist(0, good.length ~/ 2)), isNot(isNull));
    });

    test('pulihkan tidak mengubah data kalau file ditolak', () async {
      final a = await _seeded();
      final before = jsonEncode(await _norm(a));
      try {
        await _svc(a).read(utf8.encode('sampah'));
      } on BackupException catch (_) {}
      expect(jsonEncode(await _norm(a)), before);
    });
  });

  group('gabung', () {
    test(
      'baris baru ditambah, yang lebih baru menang, seri tetap lokal',
      () async {
        var t = 1000;
        final a = await _seeded(now: () => t);
        final bytes = await _svc(a, now: () => t).create();

        // HP kedua memuat cadangan, lalu keduanya berubah.
        final b = MemoryStore(now: () => t);
        final sb = _svc(b, now: () => t);
        await sb.restore(await sb.read(bytes), RestoreMode.ganti);

        t = 2000;
        final repoB = JastipRepository(b);
        await repoB.load();
        await repoB.saveOrder(
          repoB.orderById('3')!.copyWith(variant: 'Dari HP B'),
        );
        await repoB.saveOrder(
          const Order(
            eventId: 'e1',
            name: 'Baru di B',
            brand: 'Azane',
            size: 'M',
            customer: 'Rina',
            wa: '0899000111',
          ),
        );
        t = 3000;
        final repoA = JastipRepository(a);
        await repoA.load();
        await repoA.saveOrder(
          repoA.orderById('4')!.copyWith(variant: 'Dari A'),
        );

        final fromB = await _svc(b, now: () => t).create();
        final sa = _svc(a, now: () => t);
        final res = await sa.restore(await sa.read(fromB), RestoreMode.gabung);
        expect(res.stats['orders']!.added, 1);
        expect(res.stats['orders']!.updated, 1);

        await repoA.load();
        expect(repoA.allOrders, hasLength(11));
        expect(repoA.orderById('3')!.variant, 'Dari HP B');
        expect(repoA.orderById('4')!.variant, 'Dari A');
        expect(repoA.allOrders.any((o) => o.name == 'Baru di B'), isTrue);
      },
    );

    test('hapus yang lebih baru menang, hapus lama kalah dari ubahan baru', () {
      Map<String, Object?> ord(String id, int up, {int? del}) => {
        'uid': id,
        'event_uid': 'e1',
        'customer_uid': 'c1',
        'name': 'x',
        'brand': 'b',
        'size': 'M',
        'status': 'baru',
        'updated_at': up,
        'deleted_at': del,
      };
      final base = {for (final t in tableNames) t: <Map<String, Object?>>[]};
      final events = [
        {
          'uid': 'e1',
          'name': 'E',
          'start_date': '2026-01-01',
          'end_date': '2026-01-01',
          'updated_at': 1,
          'deleted_at': null,
        },
      ];
      final local = {
        ...base,
        'events': events,
        'orders': [ord('a', 100), ord('b', 300)],
      };
      final incoming = {
        ...base,
        'events': events,
        'orders': [ord('a', 200, del: 200), ord('b', 200, del: 200)],
      };
      final m = mergeTables(local, incoming, now: 999);
      final byId = {for (final o in m.tables['orders']!) o['uid']: o};
      expect(byId['a']!['deleted_at'], 200); // hapus lebih baru
      expect(byId['b']!['deleted_at'], isNull); // ubahan lokal lebih baru
    });

    test('pelanggan dengan nomor sama dari dua HP disatukan', () {
      Map<String, Object?> cust(String id, String name, int up) => {
        'uid': id,
        'name': name,
        'wa_norm': '62812',
        'wa_raw': '0812',
        'updated_at': up,
        'deleted_at': null,
      };
      Map<String, Object?> ord(String id, String c) => {
        'uid': id,
        'event_uid': 'e1',
        'customer_uid': c,
        'name': 'x',
        'brand': 'b',
        'size': 'M',
        'status': 'baru',
        'updated_at': 1,
        'deleted_at': null,
      };
      final ev = [
        {
          'uid': 'e1',
          'name': 'E',
          'start_date': '2026-01-01',
          'end_date': '2026-01-01',
          'updated_at': 1,
          'deleted_at': null,
        },
      ];
      final base = {for (final t in tableNames) t: <Map<String, Object?>>[]};
      final m = mergeTables(
        {
          ...base,
          'events': ev,
          'customers': [cust('c1', 'Siti', 1)],
          'orders': [ord('o1', 'c1')],
        },
        {
          ...base,
          'events': ev,
          'customers': [cust('c2', 'siti ', 1)],
          'orders': [ord('o2', 'c2')],
        },
        now: 50,
      );
      final live = [
        for (final c in m.tables['customers']!)
          if (c['deleted_at'] == null) c['uid'],
      ];
      expect(live, ['c1']);
      expect(
        [for (final o in m.tables['orders']!) o['customer_uid']],
        ['c1', 'c1'],
      );
    });

    test(
      'data tidak sah dirapikan: Dibeli tanpa bayar, titipan tanpa bazaar',
      () {
        final base = {for (final t in tableNames) t: <Map<String, Object?>>[]};
        Map<String, Object?> ord(String id, String ev, String st, int paid) => {
          'uid': id,
          'event_uid': ev,
          'customer_uid': '',
          'name': 'x',
          'brand': 'b',
          'size': 'M',
          'status': st,
          'paid': paid,
          'updated_at': 1,
          'deleted_at': null,
        };
        final out = sanitize({
          ...base,
          'events': [
            {
              'uid': 'e1',
              'name': 'E',
              'start_date': '2026-01-01',
              'end_date': '2026-01-01',
              'updated_at': 1,
              'deleted_at': null,
            },
          ],
          'orders': [
            ord('a', 'e1', 'dibeli', 0),
            ord('b', 'hilang', 'baru', 0),
          ],
        }, now: 9);
        expect(out['orders']!.single['uid'], 'a');
        expect(out['orders']!.single['paid'], 1);
      },
    );
  });

  group('urungkan dan otomatis', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('jastip_test'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('Urungkan mengembalikan data sebelum pemulihan', () async {
      final a = await _seeded();
      final bytes = await _svc(a).create();
      final target = MemoryStore(
        events: sampleEvents,
        orders: sampleOrders.take(2).toList(),
      );
      final before = jsonEncode(await _norm(target));
      final svc = _svc(target, dir: dir);
      expect(await svc.canUndo(), isFalse);
      await svc.restore(await svc.read(bytes), RestoreMode.ganti);
      expect((await target.loadOrders()), hasLength(10));
      expect(await svc.canUndo(), isTrue);
      await svc.undo();
      expect(jsonEncode(await _norm(target)), before);
      expect(await svc.canUndo(), isFalse);
    });

    test('cadangan otomatis: seminggu sekali, simpan 3 terakhir', () async {
      var t = DateTime(2026, 12, 1).millisecondsSinceEpoch;
      final s = await _seeded();
      final svc = BackupService(s, now: () => t, snapshotDir: dir);
      expect(await svc.autoBackupIfDue(), isTrue);
      expect(await svc.autoBackupIfDue(), isFalse); // belum seminggu
      for (var i = 0; i < 4; i++) {
        t += const Duration(days: 8).inMilliseconds;
        expect(await svc.autoBackupIfDue(), isTrue);
      }
      final files = [
        for (final f in dir.listSync())
          if (f.uri.pathSegments.last.startsWith('otomatis-')) f,
      ];
      expect(files, hasLength(3));
      // Bisa dibaca kembali.
      final bytes = await (files.first as File).readAsBytes();
      final p = await svc.read(Uint8List.fromList(bytes));
      expect(p.counts['orders'], 10);
      await s.saveSetting('auto_backup', '0');
      t += const Duration(days: 30).inMilliseconds;
      expect(await svc.autoBackupIfDue(), isFalse);
    });
  });
}
