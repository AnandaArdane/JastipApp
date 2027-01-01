import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/backup_platform.dart';
import '../../data/excel_import.dart';
import '../../data/jastip_repository.dart';
import '../orders/order.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/svg_icon.dart';
import 'backup_screen.dart';
import 'backup_widgets.dart';
import 'restore_screen.dart' show SectionLabel;

enum _Step { pick, preview, done, problem }

/// Impor dari Excel (.xlsx): pilih file, pratinjau (apa yang masuk, dilewati,
/// ditolak), lalu simpan. Data tidak berubah sebelum tombol Impor.
class ImportExcelScreen extends StatefulWidget {
  const ImportExcelScreen({
    super.key,
    required this.repository,
    required this.platform,
    this.now = DateTime.now,
  });

  final JastipRepository repository;
  final BackupPlatform platform;
  final DateTime Function() now;

  @override
  State<ImportExcelScreen> createState() => _ImportExcelScreenState();
}

class _ImportExcelScreenState extends State<ImportExcelScreen> {
  final _toast = ToastController();
  final _fallback = TextEditingController();
  _Step _step = _Step.pick;
  bool _busy = false;
  String _fileName = '';
  ExcelImport? _import;
  ImportPlan? _plan;
  ImportResult? _result;
  ExcelProblem? _problem;
  bool _undone = false;

  JastipRepository get _repo => widget.repository;

  @override
  void dispose() {
    _toast.dispose();
    _fallback.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final f = await widget.platform.pickFile();
    if (f == null) return;
    setState(() => _busy = true);
    try {
      final imp = ExcelImport.read(f.bytes);
      final d = widget.now();
      _fallback.text = 'Impor Excel ${d.day} ${monthShort(d.month)} ${d.year}';
      if (!mounted) return;
      setState(() {
        _fileName = f.name;
        _import = imp;
        _plan = imp.plan(_repo, fallbackEvent: _fallback.text);
        _step = _Step.preview;
        _busy = false;
      });
    } on ExcelImportException catch (e) {
      if (!mounted) return;
      setState(() {
        _fileName = f.name;
        _problem = e.problem;
        _step = _Step.problem;
        _busy = false;
      });
    }
  }

  void _replan() => setState(
    () => _plan = _import!.plan(_repo, fallbackEvent: _fallback.text),
  );

  Future<void> _apply() async {
    setState(() => _busy = true);
    try {
      // Titik kembali dulu, supaya impor ini bisa diurungkan.
      final svc = await backupServiceFor(_repo, widget.platform);
      await svc.saveUndoPoint();
      final r = await _plan!.apply(_repo);
      if (!mounted) return;
      setState(() {
        _result = r;
        _step = _Step.done;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast.show('Gagal menyimpan. Coba lagi.');
    }
  }

  Future<void> _undo() async {
    final svc = await backupServiceFor(_repo, widget.platform);
    try {
      await svc.undo();
      await _repo.load();
      if (mounted) setState(() => _undone = true);
      _toast.show('Impor diurungkan');
    } catch (_) {
      _toast.show('Salinan sebelumnya tidak ditemukan');
    }
  }

  Future<void> _shareProblems() async {
    final bytes = Uint8List.fromList(_plan!.problemsXlsx());
    await widget.platform.shareFile(bytes, 'baris-bermasalah.xlsx');
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(16, top + 6, 16, 30 + bottom),
            children: [
              const BackupHeader('Impor dari Excel'),
              const SizedBox(height: 10),
              ..._body(),
            ],
          ),
          AppToast(controller: _toast, bottom: 40),
        ],
      ),
    );
  }

  List<Widget> _body() => switch (_step) {
    _Step.pick => [
      BackupCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pilih file Excel (.xlsx), mis. hasil "Ekspor untuk dibaca" '
              'atau catatan lama kamu. Belum ada yang berubah sampai kamu '
              'menekan Impor.',
              style: AppText.bodySecondary,
            ),
            const SizedBox(height: 12),
            Text('Kolom yang dibaca', style: ui(14, weight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              'Wajib: Pelanggan dan Nama barang.\n'
              'Boleh: Bazaar, Nomor WA, Brand, Ukuran, Variasi, Catatan, Harga, '
              'Fee, Status, Sudah bayar.\n'
              'Sheet "Bazaar" (tanggal, lokasi) dan "Biaya" ikut dibaca kalau ada.',
              style: AppText.bodySecondary,
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      BigButton('Pilih file', onTap: _pick, busy: _busy),
    ],
    _Step.preview => _previewBody(),
    _Step.done => _doneBody(),
    _Step.problem => [
      BackupCard(
        color: AppColors.warnBg,
        borderColor: const Color(0xFFF0D58A),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _problem == ExcelProblem.noHeader
                  ? 'Judul kolom tidak dikenali'
                  : 'File ini tidak bisa dibaca',
              style: ui(16, weight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              '${_problem == ExcelProblem.noHeader ? 'Baris judul harus punya kolom "Pelanggan" dan "Nama barang".' : 'Pastikan file berformat .xlsx (bukan .xls atau .csv).'} '
              'Data di HP tidak diubah.',
              style: ui(14, color: AppColors.kosongInk, height: 1.45),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      BigButton(
        'Pilih file lain',
        onTap: () => setState(() => _step = _Step.pick),
      ),
    ],
  };

  Widget _line(String l, int n, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Text(l, style: ui(14, color: color ?? AppColors.label)),
        ),
        Text(
          '$n',
          style: mono(
            14,
            weight: FontWeight.w600,
            color: color ?? AppColors.ink,
          ),
        ),
      ],
    ),
  );

  List<Widget> _previewBody() {
    final p = _plan!;
    final bad = p.problems.length + p.costProblems.length;
    final shown = p.problems.take(30).toList();
    final warned = p.warned;
    return [
      BackupCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_fileName, style: mono(13, weight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              'Sheet "${_import!.sheetName}", ${_import!.rows.length} baris.'
              '${_import!.ignoredColumns.isEmpty ? '' : ' Kolom diabaikan: ${_import!.ignoredColumns.join(', ')}.'}',
              style: AppText.bodySecondary,
            ),
          ],
        ),
      ),
      if (_import!.needsFallbackEvent) ...[
        const SizedBox(height: 12),
        BackupCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sebagian baris tidak punya bazaar. Masukkan ke bazaar:',
                style: AppText.bodySecondary,
              ),
              const SizedBox(height: 10),
              AppTextField(
                label: 'Nama bazaar',
                controller: _fallback,
                onChanged: (_) => _replan(),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 12),
      BackupCard(
        child: Column(
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: SectionLabel('Hasil pratinjau'),
            ),
            _line('Titipan akan ditambah', p.toAdd.length),
            if (p.newEventNames.isNotEmpty)
              _line('Bazaar baru dibuat', p.newEventNames.length),
            if (p.costsToAdd.isNotEmpty)
              _line('Biaya akan ditambah', p.costsToAdd.length),
            if (p.duplicates.isNotEmpty || p.costDuplicates > 0)
              _line(
                'Sudah ada, dilewati',
                p.duplicates.length + p.costDuplicates,
              ),
            if (bad > 0)
              _line('Bermasalah, tidak diimpor', bad, color: AppColors.danger),
          ],
        ),
      ),
      if (warned.isNotEmpty) ...[
        const SizedBox(height: 12),
        BackupCard(
          color: AppColors.warnBg,
          borderColor: const Color(0xFFF0D58A),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${warned.length} baris dibetulkan otomatis',
                style: ui(14, weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              for (final r in warned.take(8))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Baris ${r.line}: ${r.warnings.join('; ')}',
                    style: ui(13, color: AppColors.kosongInk, height: 1.4),
                  ),
                ),
              if (warned.length > 8)
                Text(
                  'dan ${warned.length - 8} baris lain',
                  style: ui(13, color: AppColors.kosongInk),
                ),
            ],
          ),
        ),
      ],
      if (bad > 0) ...[
        const SizedBox(height: 12),
        BackupCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Baris bermasalah', style: ui(14, weight: FontWeight.w800)),
              const SizedBox(height: 6),
              for (final r in shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Baris ${r.line}: ${r.errors.join('; ')}',
                    style: ui(13, color: AppColors.danger, height: 1.4),
                  ),
                ),
              for (final c in p.costProblems.take(5))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Biaya, baris ${c.line}: ${c.errors.join('; ')}',
                    style: ui(13, color: AppColors.danger, height: 1.4),
                  ),
                ),
              if (p.problems.length > shown.length)
                Text(
                  'dan ${p.problems.length - shown.length} baris lain',
                  style: AppText.bodySecondary,
                ),
              const SizedBox(height: 6),
              Text(
                'Baris ini dilewati. Simpan, betulkan di Excel, lalu impor lagi: '
                'yang sudah masuk tidak akan ganda.',
                style: AppText.bodySecondary,
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 16),
      BigButton(
        p.hasWork
            ? 'Impor ${p.toAdd.length} titipan'
            : 'Tidak ada yang diimpor',
        onTap: p.hasWork ? _apply : null,
        busy: _busy,
      ),
      if (p.problems.isNotEmpty) ...[
        const SizedBox(height: 10),
        BigButton(
          'Simpan baris bermasalah',
          primary: false,
          onTap: _shareProblems,
        ),
      ],
      const SizedBox(height: 10),
      BigButton(
        'Pilih file lain',
        primary: false,
        onTap: () => setState(() => _step = _Step.pick),
      ),
    ];
  }

  List<Widget> _doneBody() {
    final r = _result!;
    return [
      const SizedBox(height: 20),
      Center(
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: _undone ? AppColors.ink3 : AppColors.beli,
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: SvgIcon(
              Icons24.check,
              size: 36,
              color: Color(0xFFFFFFFF),
              weight: IconWeight.strong,
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      Center(
        child: Text(
          _undone ? 'Impor diurungkan' : 'Data diimpor',
          style: ui(24, weight: FontWeight.w800, letterSpacingEm: -.02),
        ),
      ),
      const SizedBox(height: 16),
      BackupCard(
        child: Column(
          children: [
            _line('Titipan ditambah', r.orders),
            if (r.events > 0) _line('Bazaar baru', r.events),
            if (r.costs > 0) _line('Biaya ditambah', r.costs),
            if (r.skipped > 0) _line('Sudah ada, dilewati', r.skipped),
            if (r.rejected > 0) _line('Bermasalah, tidak diimpor', r.rejected),
          ],
        ),
      ),
      const SizedBox(height: 16),
      BigButton(
        'Lihat bazaar',
        onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
      if (!_undone) ...[
        const SizedBox(height: 10),
        BigButton('Urungkan impor', primary: false, onTap: _undo),
      ],
    ];
  }
}
