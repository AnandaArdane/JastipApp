import 'drive_sheets.dart';
import 'jastip_store.dart';
import 'report_export.dart';

/// Cara menyimpan ke Google Sheets.
enum SheetsMode {
  /// Timpa satu Sheet "Laporan Jastip" (id diingat di aplikasi).
  overwrite,

  /// Buat Sheet baru bertanggal setiap ekspor.
  dated,
}

class SheetsExportResult {
  const SheetsExportResult(this.file, this.title, {required this.replaced});
  final DriveFile file;
  final String title;

  /// true bila Sheet lama ditimpa.
  final bool replaced;
}

/// Mengekspor laporan ke Google Sheets dan mengingat Sheet terakhir.
class SheetsExportService {
  SheetsExportService(this.uploader, this.store, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final SheetsUploader uploader;
  final JastipStore store;
  final DateTime Function() _now;

  static const baseTitle = 'Laporan Jastip';
  static const idKey = 'sheets_file_id';
  static const lastKey = 'sheets_last_at';
  static const linkKey = 'sheets_link';

  static String datedTitle(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '$baseTitle ${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}.${two(t.minute)}';
  }

  Future<DateTime?> lastExportAt() async {
    final v = int.tryParse(await store.loadSetting(lastKey) ?? '');
    return v == null ? null : DateTime.fromMillisecondsSinceEpoch(v);
  }

  Future<String?> lastLink() async {
    final v = await store.loadSetting(linkKey);
    return v == null || v.isEmpty ? null : v;
  }

  Future<SheetsExportResult> export(
    ReportSheets sheets,
    SheetsMode mode,
  ) async {
    final bytes = sheets.toXlsx();
    if (bytes.isEmpty) throw DriveException('File Excel gagal dibuat.');
    final now = _now();
    final overwrite = mode == SheetsMode.overwrite;
    final oldId = overwrite ? await store.loadSetting(idKey) : null;
    final title = overwrite ? baseTitle : datedTitle(now);
    final file = await uploader.upload(
      xlsx: bytes,
      title: title,
      replaceId: oldId == null || oldId.isEmpty ? null : oldId,
    );
    if (overwrite) await store.saveSetting(idKey, file.id);
    await store.saveSetting(lastKey, '${now.millisecondsSinceEpoch}');
    await store.saveSetting(linkKey, file.link);
    return SheetsExportResult(
      file,
      title,
      replaced: overwrite && oldId != null && oldId == file.id,
    );
  }
}
