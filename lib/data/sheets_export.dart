import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'jastip_store.dart';
import 'report_export.dart';

/// Cara menyimpan ke Google Sheets.
enum SheetsMode {
  /// Perbarui Sheet yang terhubung (tab diganti isinya).
  overwrite,

  /// Buat file Google Sheet baru bertanggal setiap ekspor.
  dated,
}

class SheetsException implements Exception {
  SheetsException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Mengirim data ke web app Apps Script milik pengguna.
abstract class SheetsSender {
  /// Kirim [body] (JSON) ke [url]; kembalikan link Sheet.
  Future<String> send(String url, Map<String, Object?> body);
}

class AppsScriptSender implements SheetsSender {
  AppsScriptSender({http.Client? client}) : _http = client ?? http.Client();
  final http.Client _http;

  @override
  Future<String> send(String url, Map<String, Object?> body) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      throw SheetsException('Alamat web app tidak valid.');
    }
    try {
      // Apps Script menjawab POST dengan pengalihan 302 ke alamat hasil.
      // POST sudah diproses di Google; hasilnya diambil dengan GET.
      final req = http.Request('POST', uri)
        ..followRedirects = false
        ..headers['Content-Type'] = 'text/plain;charset=utf-8'
        ..body = jsonEncode(body);
      var res = await http.Response.fromStream(
        await _http.send(req).timeout(const Duration(seconds: 90)),
      );
      var hops = 0;
      while ({301, 302, 303, 307, 308}.contains(res.statusCode) && hops++ < 5) {
        final loc = res.headers['location'];
        if (loc == null) break;
        res = await _http
            .get(uri.resolve(loc))
            .timeout(const Duration(seconds: 90));
      }
      if (res.statusCode != 200) {
        throw SheetsException(
          'Google menjawab ${res.statusCode}. Cek alamat web app dan pastikan akses "Siapa saja".',
        );
      }
      final Object? json;
      try {
        json = jsonDecode(utf8.decode(res.bodyBytes));
      } catch (_) {
        throw SheetsException(
          'Jawaban bukan dari skrip Jastip. Cek alamat web app (harus berakhiran /exec) dan akses "Siapa saja".',
        );
      }
      if (json is! Map || json['ok'] != true) {
        final err = json is Map ? json['error'] : null;
        throw SheetsException(
          err == 'token'
              ? 'Token tidak cocok. Salin ulang skrip dari aplikasi dan deploy versi baru.'
              : 'Skrip gagal: ${err ?? 'tidak diketahui'}',
        );
      }
      return (json['url'] as String?) ?? '';
    } on SheetsException {
      rethrow;
    } catch (_) {
      throw SheetsException('Tidak bisa terhubung ke Google. Cek koneksi.');
    }
  }
}

class SheetsExportResult {
  const SheetsExportResult(this.link, this.title, {required this.newFile});
  final String link;
  final String title;
  final bool newFile;
}

/// Pengaturan dan pengiriman ekspor Google Sheets.
class SheetsExportService {
  SheetsExportService(this.sender, this.store, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final SheetsSender sender;
  final JastipStore store;
  final DateTime Function() _now;

  static const baseTitle = 'Laporan Jastip';
  static const urlKey = 'sheets_url';
  static const tokenKey = 'sheets_token';
  static const lastKey = 'sheets_last_at';
  static const linkKey = 'sheets_link';

  static String datedTitle(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '$baseTitle ${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}.${two(t.minute)}';
  }

  static String newToken([Random? rnd]) {
    final r = rnd ?? Random.secure();
    const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(24, (_) => chars[r.nextInt(chars.length)]).join();
  }

  /// Token rahasia; dibuat sekali lalu diingat.
  Future<String> token() async {
    final t = await store.loadSetting(tokenKey);
    if (t != null && t.isNotEmpty) return t;
    final n = newToken();
    await store.saveSetting(tokenKey, n);
    return n;
  }

  Future<String?> url() async {
    final v = await store.loadSetting(urlKey);
    return v == null || v.isEmpty ? null : v;
  }

  Future<DateTime?> lastExportAt() async {
    final v = int.tryParse(await store.loadSetting(lastKey) ?? '');
    return v == null ? null : DateTime.fromMillisecondsSinceEpoch(v);
  }

  Future<String?> lastLink() async {
    final v = await store.loadSetting(linkKey);
    return v == null || v.isEmpty ? null : v;
  }

  /// Uji sambungan dan simpan alamat bila berhasil. Mengembalikan link Sheet.
  Future<String> connect(String url) async {
    final u = url.trim();
    final link = await sender.send(u, {
      'token': await token(),
      'action': 'ping',
    });
    await store.saveSetting(urlKey, u);
    return link;
  }

  Future<void> disconnect() async {
    await store.saveSetting(urlKey, '');
    await store.saveSetting(tokenKey, newToken());
  }

  Future<SheetsExportResult> export(
    ReportSheets sheets,
    SheetsMode mode,
  ) async {
    final target = await url();
    if (target == null) throw SheetsException('Google Sheets belum diatur.');
    final now = _now();
    final dated = mode == SheetsMode.dated;
    final title = dated ? datedTitle(now) : baseTitle;
    final link = await sender.send(target, {
      'token': await token(),
      'action': 'export',
      'newFile': dated,
      'title': title,
      'sheets': sheets.sheets,
    });
    await store.saveSetting(lastKey, '${now.millisecondsSinceEpoch}');
    await store.saveSetting(linkKey, link);
    return SheetsExportResult(link, title, newFile: dated);
  }
}
