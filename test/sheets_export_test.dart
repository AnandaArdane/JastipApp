import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jastip_app/data/apps_script_source.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/data/report_export.dart';
import 'package:jastip_app/data/sheets_export.dart';

import 'sample_data.dart';

class _Fake implements SheetsSender {
  final sent = <(String, Map<String, Object?>)>[];
  String link = 'https://sheet/1';
  @override
  Future<String> send(String url, Map<String, Object?> body) async {
    sent.add((url, body));
    return link;
  }
}

void main() {
  group('AppsScriptSender', () {
    test('POST lalu ikuti pengalihan 302 dengan GET', () async {
      final calls = <http.BaseRequest>[];
      final s = AppsScriptSender(
        client: MockClient.streaming((req, body) async {
          calls.add(req);
          if (req.method == 'POST') {
            return http.StreamedResponse(
              const Stream.empty(),
              302,
              headers: {
                'location': 'https://script.googleusercontent.com/echo?x=1',
              },
            );
          }
          return http.StreamedResponse(
            Stream.value(utf8.encode('{"ok":true,"url":"https://sheet/9"}')),
            200,
          );
        }),
      );
      final link = await s.send('https://script.google.com/macros/s/abc/exec', {
        'token': 't',
      });
      expect(link, 'https://sheet/9');
      expect(calls.map((c) => c.method), ['POST', 'GET']);
      expect(calls.first.followRedirects, isFalse);
    });

    test('token salah dan jawaban bukan JSON dijelaskan', () async {
      final bad = AppsScriptSender(
        client: MockClient(
          (_) async => http.Response('{"ok":false,"error":"token"}', 200),
        ),
      );
      expect(
        () => bad.send('https://x/exec', {}),
        throwsA(
          isA<SheetsException>().having(
            (e) => e.message,
            'm',
            contains('Token'),
          ),
        ),
      );
      final html = AppsScriptSender(
        client: MockClient((_) async => http.Response('<html>', 200)),
      );
      expect(
        () => html.send('https://x/exec', {}),
        throwsA(
          isA<SheetsException>().having(
            (e) => e.message,
            'm',
            contains('/exec'),
          ),
        ),
      );
      expect(() => bad.send('http://x', {}), throwsA(isA<SheetsException>()));
    });
  });

  group('SheetsExportService', () {
    Future<(JastipRepository, MemoryStore)> repo() async {
      final store = MemoryStore(events: sampleEvents, orders: sampleOrders);
      final r = JastipRepository(store);
      await r.load();
      return (r, store);
    }

    test('belum diatur: ditolak', () async {
      final (r, store) = await repo();
      final svc = SheetsExportService(_Fake(), store);
      expect(
        () => svc.export(ReportSheets.fromRepository(r), SheetsMode.overwrite),
        throwsA(isA<SheetsException>()),
      );
    });

    test('connect menyimpan URL; token tetap dan dikirim', () async {
      final (r, store) = await repo();
      final f = _Fake();
      final svc = SheetsExportService(
        f,
        store,
        now: () => DateTime(2026, 12, 21, 14, 5),
      );
      await svc.connect('  https://s/exec ');
      expect(await svc.url(), 'https://s/exec');
      expect(f.sent.single.$2['action'], 'ping');
      final token = await svc.token();
      expect(token, hasLength(24));
      expect(f.sent.single.$2['token'], token);

      final a = await svc.export(
        ReportSheets.fromRepository(r),
        SheetsMode.overwrite,
      );
      expect(a.newFile, false);
      expect(f.sent.last.$2['newFile'], false);
      expect(f.sent.last.$2['title'], 'Laporan Jastip');
      expect((f.sent.last.$2['sheets'] as Map).keys, contains('Titipan'));
      expect(jsonEncode(f.sent.last.$2), isNotEmpty);

      final b = await svc.export(
        ReportSheets.fromRepository(r),
        SheetsMode.dated,
      );
      expect(b.newFile, true);
      expect(f.sent.last.$2['title'], 'Laporan Jastip 2026-12-21 14.05');
      expect(await svc.lastLink(), 'https://sheet/1');
      expect(await svc.lastExportAt(), DateTime(2026, 12, 21, 14, 5));
    });

    test('putuskan: URL hilang dan token berganti', () async {
      final (_, store) = await repo();
      final svc = SheetsExportService(_Fake(), store);
      await svc.connect('https://s/exec');
      final old = await svc.token();
      await svc.disconnect();
      expect(await svc.url(), isNull);
      expect(await svc.token(), isNot(old));
    });
  });

  test('skrip: token diganti, sama dengan apps_script/Code.gs', () {
    expect(appsScriptFor('ABC'), contains("const TOKEN = 'ABC';"));
    expect(appsScriptFor('ABC'), isNot(contains('__TOKEN__')));
  });
}
