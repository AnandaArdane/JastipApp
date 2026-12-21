import 'dart:convert';

import 'package:http/http.dart' as http;

import 'google_auth.dart';

/// Hasil unggah ke Google Drive.
class DriveFile {
  const DriveFile(this.id, this.link);
  final String id;
  final String link;
}

/// Mengunggah file Excel ke Google Drive sebagai Google Sheet.
abstract class SheetsUploader {
  /// Email akun Google yang tersambung, null bila belum.
  Future<String?> signedInEmail();

  /// Masuk Google lebih dulu (boleh memunculkan layar masuk).
  Future<void> connect();

  Future<void> signOut();

  /// Unggah [xlsx] ke folder Jastip sebagai Google Sheet bernama [title].
  /// Bila [replaceId] ada dan filenya masih ada (tidak di tempat sampah),
  /// isinya ditimpa. Kalau tidak, dibuat Sheet baru.
  Future<DriveFile> upload({
    required List<int> xlsx,
    required String title,
    String? replaceId,
  });
}

class DriveException implements Exception {
  DriveException(this.message, {this.status});
  final String message;
  final int? status;
  @override
  String toString() => message;
}

/// Klien REST Drive v3 dengan scope `drive.file`.
class DriveSheetsUploader implements SheetsUploader {
  DriveSheetsUploader({
    this.auth = const DeviceGoogleAuth(),
    http.Client? client,
    this.folderName = 'Jastip',
  }) : _http = client ?? http.Client();

  final GoogleAuth auth;
  final String folderName;
  final http.Client _http;

  static const sheetMime = 'application/vnd.google-apps.spreadsheet';
  static const folderMime = 'application/vnd.google-apps.folder';
  static const xlsxMime =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
  static const _api = 'https://www.googleapis.com/drive/v3/files';
  static const _upload = 'https://www.googleapis.com/upload/drive/v3/files';

  @override
  Future<String?> signedInEmail() => auth.signedInEmail();

  @override
  Future<void> connect() async {
    await auth.accessToken();
  }

  @override
  Future<void> signOut() => auth.signOut();

  /// Kirim permintaan dengan token; sekali ulang dengan token baru bila 401.
  Future<http.Response> _send(
    String method,
    Uri url, {
    Map<String, String> headers = const {},
    List<int>? body,
  }) async {
    Future<http.Response> once(bool refresh) async {
      final token = await auth.accessToken(refresh: refresh);
      final req = http.Request(method, url)
        ..headers.addAll({...headers, 'Authorization': 'Bearer $token'});
      if (body != null) req.bodyBytes = body;
      return http.Response.fromStream(await _http.send(req));
    }

    var res = await once(false);
    if (res.statusCode == 401) res = await once(true);
    return res;
  }

  Map<String, dynamic> _json(http.Response r, String what) {
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw DriveException(
        r.statusCode == 403
            ? 'Google menolak akses ($what). Pastikan Drive API aktif dan akun ini terdaftar sebagai test user.'
            : '$what gagal (${r.statusCode}).',
        status: r.statusCode,
      );
    }
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  }

  /// ID folder Jastip; dibuat bila belum ada. Dengan scope drive.file hanya
  /// folder buatan aplikasi ini yang kelihatan.
  Future<String> _folderId() async {
    final q =
        "name = '${folderName.replaceAll("'", r"\'")}' and mimeType = '$folderMime' and trashed = false";
    final found = _json(
      await _send(
        'GET',
        Uri.parse(_api).replace(
          queryParameters: {'q': q, 'fields': 'files(id)', 'pageSize': '1'},
        ),
      ),
      'Mencari folder',
    );
    final files = (found['files'] as List?) ?? const [];
    if (files.isNotEmpty) return (files.first as Map)['id'] as String;
    final made = _json(
      await _send(
        'POST',
        Uri.parse(_api).replace(queryParameters: {'fields': 'id'}),
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: utf8.encode(
          jsonEncode({'name': folderName, 'mimeType': folderMime}),
        ),
      ),
      'Membuat folder',
    );
    return made['id'] as String;
  }

  DriveFile _file(Map<String, dynamic> m) =>
      DriveFile(m['id'] as String, (m['webViewLink'] as String?) ?? '');

  @override
  Future<DriveFile> upload({
    required List<int> xlsx,
    required String title,
    String? replaceId,
  }) async {
    if (replaceId != null) {
      final res = await _send(
        'PATCH',
        Uri.parse('$_upload/$replaceId').replace(
          queryParameters: {
            'uploadType': 'media',
            'fields': 'id,webViewLink,trashed',
          },
        ),
        headers: {'Content-Type': xlsxMime},
        body: xlsx,
      );
      // 404/403: Sheet sudah dihapus, atau tidak terlihat oleh aplikasi ini
      // (mis. id dari cadangan HP lain). Buat yang baru.
      if (res.statusCode != 404 && res.statusCode != 403) {
        final m = _json(res, 'Memperbarui Sheet');
        if (m['trashed'] != true) return _file(m);
      }
    }
    final folder = await _folderId();
    const boundary = 'jastip-sheets-boundary';
    final meta = jsonEncode({
      'name': title,
      'mimeType': sheetMime,
      'parents': [folder],
    });
    final body = <int>[
      ...utf8.encode(
        '--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n$meta\r\n'
        '--$boundary\r\nContent-Type: $xlsxMime\r\n\r\n',
      ),
      ...xlsx,
      ...utf8.encode('\r\n--$boundary--'),
    ];
    final res = await _send(
      'POST',
      Uri.parse(_upload).replace(
        queryParameters: {
          'uploadType': 'multipart',
          'fields': 'id,webViewLink',
        },
      ),
      headers: {'Content-Type': 'multipart/related; boundary=$boundary'},
      body: body,
    );
    return _file(_json(res, 'Mengunggah Sheet'));
  }
}
