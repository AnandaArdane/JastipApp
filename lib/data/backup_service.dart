import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'backup_merge.dart';
import 'codec.dart';
import 'jastip_store.dart';
import 'uid.dart';

const backupFormat = 'catatan-jastip-backup';

/// Penanda awal file terkunci kata sandi.
const _magic = [0x4A, 0x53, 0x54, 0x50]; // "JSTP"

/// Mengapa sebuah file cadangan tidak bisa dipakai.
enum BackupProblem {
  /// Bukan file cadangan Catatan Jastip.
  notBackup,

  /// File terkunci dan kata sandi belum diberikan.
  needsPassword,
  wrongPassword,

  /// Dibuat oleh versi aplikasi yang lebih baru.
  newer,

  /// Isi rusak atau tidak lengkap.
  corrupt,
}

class BackupException implements Exception {
  BackupException(this.problem);
  final BackupProblem problem;

  @override
  String toString() => 'BackupException($problem)';
}

enum RestoreMode { gabung, ganti }

/// Isi file cadangan yang sudah dibaca dan diperiksa, belum diterapkan.
class BackupPreview {
  BackupPreview({
    required this.schemaVersion,
    required this.appVersion,
    required this.exportedAt,
    required this.deviceId,
    required this.encrypted,
    required this.tables,
  });

  final int schemaVersion;
  final String appVersion;
  final DateTime exportedAt;
  final String deviceId;
  final bool encrypted;
  final TableRows tables;

  /// Jumlah baris hidup (belum terhapus) per tabel.
  Map<String, int> get counts => {
    for (final e in tables.entries)
      e.key: e.value.where((r) => r['deleted_at'] == null).length,
  };
}

class RestoreResult {
  RestoreResult(this.stats, this.mode);
  final Map<String, TableStats> stats;
  final RestoreMode mode;
}

/// Membuat, membaca, dan memulihkan file cadangan.
///
/// File = JSON berversi, dikompres gzip, dan (opsional) dikunci kata sandi
/// dengan AES-256-GCM (kunci dari PBKDF2-HMAC-SHA256, garam acak per file).
class BackupService {
  BackupService(
    this.store, {
    this.appVersion = '1.0.0',
    this.kdfIterations = 150000,
    int Function()? now,
    this.snapshotDir,
  }) : now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final JastipStore store;
  final String appVersion;
  final int kdfIterations;
  final int Function() now;

  /// Folder salinan sebelum pemulihan (untuk Urungkan) dan cadangan otomatis.
  final Directory? snapshotDir;

  static const _undoName = 'sebelum-pulihkan.json.gz';

  Future<String> _deviceId() async {
    var id = await store.loadSetting('device_id');
    if (id == null) {
      id = newUid();
      await store.saveSetting('device_id', id);
    }
    return id;
  }

  TableRows _exportable(TableRows all) => {
    for (final e in all.entries)
      e.key: [
        for (final r in e.value)
          if (e.key != 'settings' || !localOnlySetting(r['key'] as String)) r,
      ],
  };

  Map<String, Object?> _document(TableRows data, String deviceId) => {
    'format': backupFormat,
    'schema_version': schemaVersion,
    'app_version': appVersion,
    'exported_at': DateTime.fromMillisecondsSinceEpoch(
      now(),
      isUtc: true,
    ).toIso8601String(),
    'device_id': deviceId,
    'counts': {for (final e in data.entries) e.key: e.value.length},
    'data': data,
  };

  List<int> _pack(Map<String, Object?> doc) =>
      gzip.encode(utf8.encode(jsonEncode(doc)));

  /// Buat file cadangan dari data sekarang. Dengan [password] file dikunci.
  Future<Uint8List> create({String? password}) async {
    final doc = _document(
      _exportable(await store.dumpAll()),
      await _deviceId(),
    );
    final packed = _pack(doc);
    await store.saveSetting('last_export_at', '${now()}');
    return Uint8List.fromList(
      password == null || password.isEmpty
          ? packed
          : await _encrypt(packed, password),
    );
  }

  /// File ini dikunci kata sandi?
  static bool isEncrypted(List<int> bytes) =>
      bytes.length > 4 &&
      bytes[0] == _magic[0] &&
      bytes[1] == _magic[1] &&
      bytes[2] == _magic[2] &&
      bytes[3] == _magic[3];

  Future<List<int>> _encrypt(List<int> plain, String password) async {
    final rnd = Random.secure();
    final salt = List<int>.generate(16, (_) => rnd.nextInt(256));
    final key = await _key(password, salt, kdfIterations);
    final box = await AesGcm.with256bits().encrypt(plain, secretKey: key);
    final header = ByteData(5)
      ..setUint8(0, 1)
      ..setUint32(1, kdfIterations);
    return [
      ..._magic,
      ...header.buffer.asUint8List(),
      ...salt,
      ...box.concatenation(),
    ];
  }

  static Future<SecretKey> _key(String password, List<int> salt, int iter) =>
      Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iter,
        bits: 256,
      ).deriveKeyFromPassword(password: password, nonce: salt);

  Future<List<int>> _decrypt(List<int> bytes, String? password) async {
    if (password == null || password.isEmpty) {
      throw BackupException(BackupProblem.needsPassword);
    }
    try {
      final h = ByteData.sublistView(Uint8List.fromList(bytes), 4, 9);
      if (h.getUint8(0) != 1) throw BackupException(BackupProblem.newer);
      final iter = h.getUint32(1);
      final salt = bytes.sublist(9, 25);
      final box = SecretBox.fromConcatenation(
        bytes.sublist(25),
        nonceLength: 12,
        macLength: 16,
      );
      final key = await _key(password, salt, iter);
      return await AesGcm.with256bits().decrypt(box, secretKey: key);
    } on SecretBoxAuthenticationError {
      throw BackupException(BackupProblem.wrongPassword);
    } on BackupException {
      rethrow;
    } catch (_) {
      throw BackupException(BackupProblem.corrupt);
    }
  }

  /// Baca dan periksa file; tidak mengubah data. Melempar [BackupException].
  Future<BackupPreview> read(List<int> bytes, {String? password}) async {
    final encrypted = isEncrypted(bytes);
    List<int> packed = bytes;
    if (encrypted) packed = await _decrypt(bytes, password);
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(gzip.decode(packed)));
    } catch (_) {
      // Bukan gzip: bisa JSON polos (ekspor tangan) atau bukan cadangan.
      try {
        final j = jsonDecode(utf8.decode(packed));
        return _parse(j, encrypted);
      } catch (e) {
        if (e is BackupException) rethrow;
        throw BackupException(BackupProblem.notBackup);
      }
    }
    return _parse(json, encrypted);
  }

  BackupPreview _parse(Object? json, bool encrypted) {
    if (json is! Map || json['format'] != backupFormat) {
      throw BackupException(BackupProblem.notBackup);
    }
    final v = json['schema_version'];
    if (v is! int) throw BackupException(BackupProblem.corrupt);
    if (v > schemaVersion) throw BackupException(BackupProblem.newer);
    try {
      final data = json['data'] as Map;
      final counts = json['counts'] as Map;
      final tables = <String, List<Map<String, Object?>>>{};
      for (final t in tableNames) {
        final rows = [
          for (final r in (data[t] as List? ?? const []))
            Map<String, Object?>.from(r as Map),
        ];
        if (counts[t] != rows.length) throw const FormatException('jumlah');
        tables[t] = rows;
      }
      _dryRun(tables);
      return BackupPreview(
        schemaVersion: v,
        appVersion: '${json['app_version']}',
        exportedAt: DateTime.parse(json['exported_at'] as String),
        deviceId: '${json['device_id']}',
        encrypted: encrypted,
        tables: tables,
      );
    } catch (_) {
      throw BackupException(BackupProblem.corrupt);
    }
  }

  /// Pastikan setiap baris bisa dibaca aplikasi sebelum menyentuh data.
  void _dryRun(TableRows t) {
    for (final r in t['events']!) {
      eventFromRow(r);
    }
    for (final r in t['customers']!) {
      customerFromRow(r);
    }
    for (final r in t['orders']!) {
      orderFromRow(r);
    }
    for (final r in t['event_costs']!) {
      costFromRow(r);
    }
    for (final r in t['accounts']!) {
      accountFromRow(r);
    }
  }

  /// Terapkan [preview]. Salinan data sekarang disimpan dulu (untuk [undo]).
  Future<RestoreResult> restore(BackupPreview preview, RestoreMode mode) async {
    final local = await store.dumpAll();
    await _saveUndo(local);
    final t = now();
    final MergeResult merged;
    if (mode == RestoreMode.gabung) {
      merged = mergeTables(local, preview.tables, now: t);
    } else {
      // Ganti semua: isi file, tapi pengaturan milik HP ini dipertahankan.
      final settings = [
        for (final r in local['settings']!)
          if (localOnlySetting(r['key'] as String)) r,
        for (final r in preview.tables['settings']!)
          if (!localOnlySetting(r['key'] as String)) r,
      ];
      final tables = {...preview.tables, 'settings': settings};
      final stats = {
        for (final x in tableNames)
          x: TableStats()..added = preview.tables[x]!.length,
      };
      merged = MergeResult(sanitize(tables, now: t), stats);
    }
    await store.replaceAll(merged.tables);
    return RestoreResult(merged.stats, mode);
  }

  /// Simpan salinan data sekarang untuk [undo], mis. sebelum impor Excel.
  Future<void> saveUndoPoint() async => _saveUndo(await store.dumpAll());

  Future<void> _saveUndo(TableRows local) async {
    final dir = snapshotDir;
    if (dir == null) return;
    await dir.create(recursive: true);
    await File('${dir.path}/$_undoName')
        .writeAsBytes(_pack(_document(local, await _deviceId())), flush: true);
  }

  /// Masih ada salinan untuk Urungkan (maksimal 7 hari)?
  Future<bool> canUndo() async {
    final dir = snapshotDir;
    if (dir == null) return false;
    final f = File('${dir.path}/$_undoName');
    if (!await f.exists()) return false;
    final age = DateTime.now().difference(await f.lastModified());
    return age < const Duration(days: 7);
  }

  /// Kembalikan data seperti sebelum pemulihan terakhir.
  Future<void> undo() async {
    if (!await canUndo()) throw BackupException(BackupProblem.notBackup);
    final f = File('${snapshotDir!.path}/$_undoName');
    final p = await read(await f.readAsBytes());
    await store.replaceAll(p.tables);
    await f.delete();
  }

  /// Cadangan otomatis mingguan ke [snapshotDir], simpan 3 terakhir. Hanya jaring
  /// pengaman di HP ini. Mengembalikan true kalau file dibuat.
  Future<bool> autoBackupIfDue({
    Duration every = const Duration(days: 7),
    int keep = 3,
  }) async {
    final dir = snapshotDir;
    if (dir == null) return false;
    if (await store.loadSetting('auto_backup') == '0') return false;
    final last = int.tryParse(
      await store.loadSetting('last_auto_backup') ?? '',
    );
    if (last != null && now() - last < every.inMilliseconds) return false;
    await dir.create(recursive: true);
    final d = DateTime.fromMillisecondsSinceEpoch(now());
    final name =
        'otomatis-${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}-${d.hour.toString().padLeft(2, '0')}${d.minute.toString().padLeft(2, '0')}.json.gz';
    final doc = _document(
      _exportable(await store.dumpAll()),
      await _deviceId(),
    );
    await File('${dir.path}/$name').writeAsBytes(_pack(doc), flush: true);
    await store.saveSetting('last_auto_backup', '${now()}');
    final files = [
      for (final f in dir.listSync())
        if (f is File && f.uri.pathSegments.last.startsWith('otomatis-')) f,
    ]..sort((a, b) => a.path.compareTo(b.path));
    for (var i = 0; i < files.length - keep; i++) {
      await files[i].delete();
    }
    return true;
  }
}
