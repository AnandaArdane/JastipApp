import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'sheets_export.dart';

/// File yang dipilih pengguna.
class PickedFile {
  const PickedFile(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

/// Hal-hal yang bergantung pada HP: folder penyimpanan, lembar bagikan, dan
/// pemilih file. Dipisah supaya layar cadangan bisa diuji tanpa HP.
abstract class BackupPlatform {
  const BackupPlatform();

  /// Jumlah putaran PBKDF2 untuk kunci kata sandi.
  int get kdfIterations => 150000;

  /// Folder salinan sebelum pemulihan dan cadangan otomatis (di dalam aplikasi).
  Future<Directory> snapshotDir();

  /// Buka lembar bagikan bawaan HP (Simpan ke Files, Drive, WhatsApp, ...).
  Future<void> shareFile(Uint8List bytes, String fileName);

  /// Simpan file ke tempat pilihan pengguna (dialog simpan bawaan HP).
  /// True bila tersimpan, false bila dibatalkan.
  Future<bool> saveFile(Uint8List bytes, String fileName) async => false;

  /// Buka pemilih file; null kalau dibatalkan.
  Future<PickedFile?> pickFile();

  /// Kirim ke Google Sheets (Apps Script); null bila tidak tersedia (mis. saat uji).
  SheetsSender? get sheets => null;
}

/// Implementasi di Android dan iPhone, sama di keduanya.
class DeviceBackupPlatform extends BackupPlatform {
  const DeviceBackupPlatform();

  static final AppsScriptSender _sheets = AppsScriptSender();

  @override
  SheetsSender get sheets => _sheets;

  @override
  Future<Directory> snapshotDir() async {
    final base = await getApplicationSupportDirectory();
    return Directory(p.join(base.path, 'cadangan'));
  }

  @override
  Future<void> shareFile(Uint8List bytes, String fileName) async {
    final tmp = await getTemporaryDirectory();
    final path = p.join(tmp.path, fileName);
    await File(path).writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(path)], fileNameOverrides: [fileName]),
    );
  }

  @override
  Future<bool> saveFile(Uint8List bytes, String fileName) async {
    final path = await FilePicker.saveFile(
      dialogTitle: 'Simpan file',
      fileName: fileName,
      bytes: bytes,
    );
    return path != null;
  }

  @override
  Future<PickedFile?> pickFile() async {
    // Semua jenis file: ekstensi khusus tidak selalu dikenali di iPhone.
    final f = await FilePicker.pickFile();
    if (f == null) return null;
    return PickedFile(f.name, await f.readAsBytes());
  }
}
