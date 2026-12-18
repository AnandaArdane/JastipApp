import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/backup_platform.dart';
import '../../data/jastip_repository.dart';
import '../../data/report_export.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/press_scale.dart';
import 'backup_screen.dart';
import 'backup_widgets.dart';

/// Ekspor untuk dibaca di Excel atau Google Sheets. Salinan baca-saja, tidak
/// bisa dipulihkan ke aplikasi (untuk itu pakai Simpan cadangan).
class ExportScreen extends StatefulWidget {
  const ExportScreen({
    super.key,
    required this.repository,
    required this.platform,
    this.now = DateTime.now,
  });

  final JastipRepository repository;
  final BackupPlatform platform;
  final DateTime Function() now;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

enum _Format { xlsx, csv }

class _ExportScreenState extends State<ExportScreen> {
  final _toast = ToastController();
  _Format _format = _Format.xlsx;
  bool _all = true;
  final _chosen = <String>{};
  bool _wa = true;
  bool _busy = false;

  JastipRepository get _repo => widget.repository;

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
      final xlsx = _format == _Format.xlsx;
      final bytes = Uint8List.fromList(
        xlsx ? sheets.toXlsx() : sheets.toCsvZip(),
      );
      final name =
          'jastip-laporan-${fileStamp(widget.now())}.${xlsx ? 'xlsx' : 'zip'}';
      await widget.platform.shareFile(bytes, name);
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
                badge: 'Segera',
                body: 'Dibuat langsung di Google Drive. Menunggu sambungan ke Google Drive.',
                selected: false,
                disabled: true,
                onTap: null,
              ),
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
                                Icon(
                                  _chosen.contains(e.id)
                                      ? Icons.check_box
                                      : Icons.check_box_outline_blank,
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
                'Buat file',
                onTap: canMake ? _make : null,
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
        color: on ? AppColors.ink : null,
        border: Border.all(color: AppColors.ink, width: 1.5),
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
