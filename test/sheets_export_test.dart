import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jastip_app/data/drive_sheets.dart';
import 'package:jastip_app/data/google_auth.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/data/report_export.dart';
import 'package:jastip_app/data/sheets_export.dart';

import 'sample_data.dart';

class _FakeAuth extends GoogleAuth {
  final tokens = <String>[];
  int n = 0;
  @override
  Future<String?> signedInEmail() async => 'a@b.c';
  @override
  Future<String> accessToken({
    bool interactive = true,
    bool refresh = false,
  }) async {
    final t = 'tok${refresh ? ++n : n}';
    tokens.add(t);
    return t;
  }

  @override
  Future<void> signOut() async {}
}

http.Response _ok(Map<String, Object?> m) => http.Response(
  jsonEncode(m),
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  late List<http.Request> calls;

  DriveSheetsUploader up(http.Response Function(http.Request r) h) {
    calls = [];
    return DriveSheetsUploader(
      auth: _FakeAuth(),
      client: MockClient((r) async {
        calls.add(r);
        return h(r);
      }),
    );
  }

  test('buat Sheet baru: cari folder, buat folder, unggah multipart', () async {
    final u = up((r) {
      if (r.method == 'GET') return _ok({'files': []});
      if (r.url.path.startsWith('/upload')) {
        return _ok({'id': 'S1', 'webViewLink': 'https://sheet/S1'});
      }
      return _ok({'id': 'F1'});
    });
    final f = await u.upload(xlsx: [1, 2, 3], title: 'Laporan Jastip');
    expect(f.id, 'S1');
    expect(calls.map((c) => c.method), ['GET', 'POST', 'POST']);
    final last = calls.last;
    expect(last.url.queryParameters['uploadType'], 'multipart');
    expect(last.headers['Authorization'], 'Bearer tok0');
    final body = latin1.decode(last.bodyBytes);
    expect(
      body,
      contains('"mimeType":"application/vnd.google-apps.spreadsheet"'),
    );
    expect(body, contains('"parents":["F1"]'));
    expect(body, contains('"name":"Laporan Jastip"'));
  });

  test('pakai folder yang sudah ada', () async {
    final u = up((r) {
      if (r.method == 'GET') {
        return _ok({
          'files': [
            {'id': 'F9'},
          ],
        });
      }
      return _ok({'id': 'S2', 'webViewLink': 'x'});
    });
    await u.upload(xlsx: [1], title: 't');
    expect(calls, hasLength(2));
    expect(latin1.decode(calls.last.bodyBytes), contains('"parents":["F9"]'));
  });

  test('timpa: PATCH ke file lama, tanpa buat baru', () async {
    final u = up(
      (r) => _ok({'id': 'S1', 'webViewLink': 'l', 'trashed': false}),
    );
    final f = await u.upload(xlsx: [1], title: 't', replaceId: 'S1');
    expect(f.id, 'S1');
    expect(calls, hasLength(1));
    expect(calls.single.method, 'PATCH');
    expect(calls.single.url.path, '/upload/drive/v3/files/S1');
    expect(calls.single.headers['Content-Type'], DriveSheetsUploader.xlsxMime);
  });

  test('timpa: file lama dihapus (404 atau di sampah) -> buat baru', () async {
    for (final trashed in [false, true]) {
      final u = up((r) {
        if (r.method == 'PATCH') {
          return trashed
              ? _ok({'id': 'S1', 'trashed': true})
              : http.Response('{}', 404);
        }
        if (r.method == 'GET') return _ok({'files': []});
        if (r.url.path.startsWith('/upload')) {
          return _ok({'id': 'NEW', 'webViewLink': 'l'});
        }
        return _ok({'id': 'F1'});
      });
      final f = await u.upload(xlsx: [1], title: 't', replaceId: 'S1');
      expect(f.id, 'NEW');
    }
  });

  test('401: coba lagi sekali dengan token baru', () async {
    var n = 0;
    final u = up((r) {
      if (r.method == 'GET') return _ok({'files': []});
      return n++ == 0
          ? http.Response('{}', 401)
          : _ok({'id': 'F1', 'webViewLink': 'l'});
    });
    await u.upload(xlsx: [1], title: 't');
    expect(calls.first.headers['Authorization'], 'Bearer tok0');
    expect(calls[1].headers['Authorization'], 'Bearer tok0');
    expect(calls[2].headers['Authorization'], 'Bearer tok1');
  });

  test('403 dijelaskan dalam bahasa Indonesia', () async {
    final u = up((r) => http.Response('{}', 403));
    expect(
      () => u.upload(xlsx: [1], title: 't'),
      throwsA(
        isA<DriveException>().having(
          (e) => e.message,
          'm',
          contains('test user'),
        ),
      ),
    );
  });

  group('SheetsExportService', () {
    Future<(JastipRepository, MemoryStore)> repo() async {
      final store = MemoryStore(events: sampleEvents, orders: sampleOrders);
      final r = JastipRepository(store);
      await r.load();
      return (r, store);
    }

    test('timpa: ingat id, kedua kali memperbarui', () async {
      final (r, store) = await repo();
      final seen = <String?>[];
      final fake = _FakeUploader((replace) {
        seen.add(replace);
        return const DriveFile('S1', 'https://sheet/S1');
      });
      final svc = SheetsExportService(
        fake,
        store,
        now: () => DateTime(2026, 12, 21, 14, 5),
      );
      final s = ReportSheets.fromRepository(r);
      final a = await svc.export(s, SheetsMode.overwrite);
      final b = await svc.export(s, SheetsMode.overwrite);
      expect(seen, [null, 'S1']);
      expect(a.replaced, false);
      expect(b.replaced, true);
      expect(fake.titles.last, 'Laporan Jastip');
      expect(await svc.lastLink(), 'https://sheet/S1');
      expect(await svc.lastExportAt(), DateTime(2026, 12, 21, 14, 5));
    });

    test('bertanggal: judul memuat tanggal, id lama tidak dipakai', () async {
      final (r, store) = await repo();
      await store.saveSetting(SheetsExportService.idKey, 'OLD');
      final fake = _FakeUploader((_) => const DriveFile('N', 'l'));
      final svc = SheetsExportService(
        fake,
        store,
        now: () => DateTime(2026, 12, 21, 14, 5),
      );
      await svc.export(ReportSheets.fromRepository(r), SheetsMode.dated);
      expect(fake.titles.single, 'Laporan Jastip 2026-12-21 14.05');
      expect(fake.replaceIds.single, isNull);
      expect(await store.loadSetting(SheetsExportService.idKey), 'OLD');
    });
  });
}

class _FakeUploader implements SheetsUploader {
  _FakeUploader(this.onUpload);
  final DriveFile Function(String? replace) onUpload;
  final titles = <String>[];
  final replaceIds = <String?>[];
  @override
  Future<DriveFile> upload({
    required List<int> xlsx,
    required String title,
    String? replaceId,
  }) async {
    expect(xlsx, isNotEmpty);
    titles.add(title);
    replaceIds.add(replaceId);
    return onUpload(replaceId);
  }

  @override
  Future<void> connect() async {}
  @override
  Future<String?> signedInEmail() async => null;
  @override
  Future<void> signOut() async {}
}
