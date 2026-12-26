import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/backup_platform.dart';
import 'data/backup_service.dart';
import 'data/jastip_repository.dart';
import 'data/sqlite_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Syarat lisensi MIT: teks hak cipta ikut dalam aplikasi (muncul di halaman
  // lisensi Flutter).
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Phosphor Icons',
    ], await rootBundle.loadString('assets/licenses/phosphor-icons.txt'));
  });
  final store = await SqliteStore.open();
  final repository = JastipRepository(store);
  await repository.load();
  runApp(JastipApp(repository: repository));
  // Cadangan otomatis mingguan di HP (jaring pengaman); tidak menahan layar.
  unawaited(_autoBackup(store));
}

Future<void> _autoBackup(SqliteStore store) async {
  try {
    const platform = DeviceBackupPlatform();
    await BackupService(
      store,
      snapshotDir: await platform.snapshotDir(),
    ).autoBackupIfDue();
  } catch (_) {
    // Cadangan otomatis gagal tidak boleh mengganggu pemakaian.
  }
}
