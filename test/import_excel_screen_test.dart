import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_app/data/backup_platform.dart';
import 'package:jastip_app/data/jastip_repository.dart';
import 'package:jastip_app/data/jastip_store.dart';
import 'package:jastip_app/features/backup/import_excel_screen.dart';
import 'package:jastip_app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'test_fonts.dart';

class _Platform extends BackupPlatform {
  _Platform(this.file, this.dir);
  final PickedFile file;
  final Directory dir;
  final shared = <String>[];

  @override
  Future<Directory> snapshotDir() async => dir;
  @override
  Future<PickedFile?> pickFile() async => file;
  @override
  Future<void> shareFile(Uint8List bytes, String fileName) async =>
      shared.add(fileName);
}

Uint8List _xlsx() {
  final book = Excel.createExcel();
  book.rename(book.getDefaultSheet()!, 'Titipan');
  final s = book['Titipan'];
  for (final r in [
    ['Bazaar', 'Pelanggan', 'Nomor WA', 'Nama barang', 'Harga', 'Fee'],
    ['B1', 'Siti', '0812', 'Abaya', '100000', '5000'],
    ['B1', '', '0813', 'Pashmina', '50000', ''],
  ]) {
    s.appendRow([for (final v in r) TextCellValue(v)]);
  }
  return Uint8List.fromList(book.encode()!);
}

/// File sungguhan tidak jalan di jam palsu test: beri waktu nyata.
Future<void> _io(WidgetTester tester) async {
  // Tiap operasi file butuh waktu nyata, lalu pump untuk melanjutkan.
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('pilih file, pratinjau, impor, urungkan', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final repo = JastipRepository(MemoryStore());
    await repo.load();
    final dir = Directory.systemTemp.createTempSync('impor');
    addTearDown(() => dir.deleteSync(recursive: true));
    final platform = _Platform(PickedFile('catatan.xlsx', _xlsx()), dir);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: ImportExcelScreen(
          repository: repo,
          platform: platform,
          now: () => DateTime(2026, 12, 21),
        ),
      ),
    );
    expect(find.text('Pilih file'), findsOneWidget);
    await tester.tap(find.text('Pilih file'));
    await tester.pumpAndSettle();

    // Pratinjau: belum ada yang tersimpan.
    expect(find.text('catatan.xlsx'), findsOneWidget);
    expect(find.text('Impor 1 titipan'), findsOneWidget);
    expect(
      find.textContaining('Baris 3: Nama pelanggan kosong'),
      findsOneWidget,
    );
    expect(find.text('Simpan baris bermasalah'), findsOneWidget);
    expect(repo.allOrders, isEmpty);

    await tester.ensureVisible(find.text('Simpan baris bermasalah'));
    await tester.tap(find.text('Simpan baris bermasalah'));
    await tester.pump();
    expect(platform.shared, ['baris-bermasalah.xlsx']);

    await tester.ensureVisible(find.text('Impor 1 titipan'));
    await tester.tap(find.text('Impor 1 titipan'));
    await _io(tester);
    expect(find.text('Data diimpor'), findsOneWidget);
    expect(repo.allOrders, hasLength(1));
    expect(repo.events.single.name, 'B1');

    await tester.ensureVisible(find.text('Urungkan impor'));
    await tester.tap(find.text('Urungkan impor'));
    await _io(tester);
    expect(find.text('Impor diurungkan'), findsWidgets);
    expect(repo.allOrders, isEmpty);
    expect(repo.events, isEmpty);
    // Hilangkan toast yang masih berjalan.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('file bukan Excel: pesan jelas, data tidak berubah', (
    tester,
  ) async {
    final repo = JastipRepository(MemoryStore());
    await repo.load();
    final dir = Directory.systemTemp.createTempSync('impor');
    addTearDown(() => dir.deleteSync(recursive: true));
    final platform = _Platform(
      PickedFile('foto.xlsx', Uint8List.fromList([1, 2, 3])),
      dir,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: ImportExcelScreen(repository: repo, platform: platform),
      ),
    );
    await tester.tap(find.text('Pilih file'));
    await tester.pumpAndSettle();
    expect(find.text('File ini tidak bisa dibaca'), findsOneWidget);
    expect(repo.allOrders, isEmpty);
  });
}
