import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/backup_platform.dart';
import '../../data/jastip_repository.dart';
import '../../data/report_export.dart';
import '../../data/sheets_export.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/svg_icon.dart';
import 'backup_screen.dart';
import 'backup_widgets.dart';
import 'sheets_setup_screen.dart';

/// Ekspor untuk dibaca di Excel atau Google Sheets. Salinan baca-saja, tidak
/// bisa dipulihkan lewat Pulihkan; file ini bisa dibaca lagi lewat Impor dari
/// Excel (tanpa pengaturan). Untuk cadangan utuh pakai Simpan cadangan.
class ExportScreen extends StatefulWidget {
  const ExportScreen({
    super.key,
    required this.repository,
    required this.platform,
    this.now = DateTime.now,
    this.launcher = launchUrl,
  });

  final JastipRepository repository;
  final BackupPlatform platform;
  final DateTime Function() now;
  final Future<bool> Function(Uri uri, {LaunchMode mode}) launcher;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

enum _Format { sheets, xlsx, csv }

class _ExportScreenState extends State<ExportScreen> {
  final _toast = ToastController();
  late _Format _format = widget.platform.sheets == null
      ? _Format.xlsx
      : _Format.sheets;
  SheetsMode _mode = SheetsMode.overwrite;
  String? _url;
  DateTime? _lastSheet;
  bool _all = true;
  final _chosen = <String>{};
  bool _wa = true;
  bool _busy = false;
  bool _save = true;

  JastipRepository get _repo => widget.repository;

  @override
  void initState() {
    super.initState();
    _loadSheetsStatus();
  }

  SheetsExportService? get _svc {
    final up = widget.platform.sheets;
    return up == null
        ? null
        : SheetsExportService(up, _repo.store, now: widget.now);
  }

  Future<void> _loadSheetsStatus() async {
    final svc = _svc;
    if (svc == null) return;
    final url = await svc.url();
    final last = await svc.lastExportAt();
    if (!mounted) return;
    setState(() {
      _url = url;
      _lastSheet = last;
    });
  }

  Future<void> _setupSheets() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SheetsSetupScreen(service: _svc!, launcher: widget.launcher),
      ),
    );
    _loadSheetsStatus();
  }

  Future<void> _makeSheet(ReportSheets sheets) async {
    try {
      final r = await _svc!.export(sheets, _mode);
      _toast.show(r.newFile ? 'Sheet "${r.title}" dibuat' : 'Sheet diperbarui');
      if (r.link.isNotEmpty) {
        await widget.launcher(
          Uri.parse(r.link),
          mode: LaunchMode.externalApplication,
        );
      }
      _loadSheetsStatus();
    } on SheetsException catch (e) {
      _toast.show(e.message);
    } catch (_) {
      _toast.show('Ekspor ke Google Sheets gagal. Cek koneksi lalu coba lagi.');
    }
  }

  @override
  void dispose() {
    _toast.dispose();
    super.dispose();
  }

  Future<void> _make() async {
    setState(() => _busy = true);
    try {
      final sheets = ReportSheets.fromRepository(
        _repo,
        eventIds: _all ? const {} : _chosen,
        includeWa: _wa,
      );
      if (_format == _Format.sheets) {
        await _makeSheet(sheets);
        return;
      }
      final xlsx = _format == _Format.xlsx;
      final bytes = Uint8List.fromList(
        xlsx ? sheets.toXlsx() : sheets.toCsvZip(),
      );
      final name =
          'jastip-laporan-${fileStamp(widget.now())}.${xlsx ? 'xlsx' : 'zip'}';
      if (_save) {
        if (await widget.platform.saveFile(bytes, name)) {
          _toast.show('File disimpan');
        }
      } else {
        await widget.platform.shareFile(bytes, name);
      }
    } catch (_) {
      _toast.show('File gagal dibuat');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final canMake = _all || _chosen.isNotEmpty;
    final sheetsOn = widget.platform.sheets != null;
    return Scaffold(
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(16, top + 6, 16, 30 + bottom),
            children: [
              const BackupHeader('Ekspor untuk dibaca'),
              const SizedBox(height: 10),
              ChoiceCard(
                title: 'Google Sheets',
                badge: sheetsOn ? null : 'Segera',
                body: sheetsOn
                    ? 'Dikirim langsung ke Google Sheet milik Anda lewat skrip Apps Script. Tanpa Google Cloud. Salinan baca-saja.'
                    : 'Dibuat langsung di Google Drive. Menunggu sambungan ke Google Drive.',
                selected: _format == _Format.sheets,
                disabled: !sheetsOn,
                onTap: sheetsOn
                    ? () => setState(() => _format = _Format.sheets)
                    : null,
              ),
              if (_format == _Format.sheets) ...[
                const SizedBox(height: 10),
                BackupCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _url == null
                            ? 'Belum diatur. Butuh sekitar 3 menit, sekali saja.'
                            : 'Tersambung ke Google Sheets Anda.',
                        style: ui(14, weight: FontWeight.w700),
                      ),
                      if (_lastSheet != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Terakhir diekspor: ${ago(_lastSheet!, widget.now())}',
                          style: ui(13, color: AppColors.ink2),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _Pill(
                            'Perbarui satu Sheet',
                            _mode == SheetsMode.overwrite,
                            () => setState(() => _mode = SheetsMode.overwrite),
                          ),
                          const SizedBox(width: 8),
                          _Pill(
                            'Sheet bertanggal',
                            _mode == SheetsMode.dated,
                            () => setState(() => _mode = SheetsMode.dated),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _mode == SheetsMode.overwrite
                            ? 'Memperbarui Sheet yang sama setiap ekspor (tab Titipan, Bazaar, dst).'
                            : 'Membuat Sheet baru setiap ekspor, mis. "Laporan Jastip 2026-12-21 14.58".',
                        style: ui(13, color: AppColors.ink2),
                      ),
                      const SizedBox(height: 8),
                      PressScale(
                        onTap: _setupSheets,
                        semanticLabel: _url == null
                            ? 'Atur Google Sheets'
                            : 'Ubah pengaturan Google Sheets',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            _url == null
                                ? 'Atur Google Sheets'
                                : 'Ubah pengaturan',
                            style: ui(14, weight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              ChoiceCard(
                title: 'File Excel (.xlsx)',
                body: 'Satu file: sheet Titipan, Bazaar, Biaya, Rekap brand, Pelanggan. Bisa dibuka di Excel dan Google Sheets.',
                selected: _format == _Format.xlsx,
                onTap: () => setState(() => _format = _Format.xlsx),
              ),
              const SizedBox(height: 10),
              ChoiceCard(
                title: 'CSV',
                body: 'Satu file per tabel, dalam zip.',
                selected: _format == _Format.csv,
                onTap: () => setState(() => _format = _Format.csv),
              ),
              if (_format != _Format.sheets) ...[
                const SectionTitleText('Setelah dibuat'),
                Row(
                  children: [
                    _Pill(
                      'Simpan ke HP',
                      _save,
                      () => setState(() => _save = true),
                    ),
                    const SizedBox(width: 8),
                    _Pill(
                      'Bagikan',
                      !_save,
                      () => setState(() => _save = false),
                    ),
                  ],
                ),
              ],
              const SectionTitleText('Isi'),
              Row(
                children: [
                  _Pill(
                    'Semua bazaar',
                    _all,
                    () => setState(() => _all = true),
                  ),
                  const SizedBox(width: 8),
                  _Pill(
                    'Pilih bazaar',
                    !_all,
                    () => setState(() => _all = false),
                  ),
                ],
              ),
              if (!_all) ...[
                const SizedBox(height: 10),
                BackupCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final e in _repo.events)
                        PressScale(
                          onTap: () => setState(() {
                            if (!_chosen.add(e.id)) _chosen.remove(e.id);
                          }),
                          semanticLabel: e.name,
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 52),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    e.name,
                                    style: ui(15, weight: FontWeight.w700),
                                  ),
                                ),
                                SvgIcon(
                                  _chosen.contains(e.id)
                                      ? Icons24.checkboxOn
                                      : Icons24.checkboxOff,
                                  size: 24,
                                  color: AppColors.ink,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              BackupCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Sertakan nomor WA pelanggan',
                        style: ui(15, weight: FontWeight.w800),
                      ),
                    ),
                    SwitchBox(
                      on: _wa,
                      onChanged: (v) => setState(() => _wa = v),
                      label: 'Sertakan nomor WA pelanggan',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              BigButton(
                _format == _Format.sheets
                    ? 'Ekspor ke Google Sheets'
                    : _save
                    ? 'Simpan file'
                    : 'Bagikan file',
                onTap: !canMake
                    ? null
                    : _format == _Format.sheets && _url == null
                    ? _setupSheets
                    : _make,
                busy: _busy,
              ),
            ],
          ),
          AppToast(controller: _toast, bottom: 40),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.on, this.onTap);
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    semanticLabel: label,
    child: Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: on ? AppColors.main : null,
        border: Border.all(color: AppColors.ink, width: AppSize.line),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: ui(
          14,
          weight: FontWeight.w800,
          color: on ? const Color(0xFFFFFFFF) : AppColors.ink,
        ),
      ),
    ),
  );
}
