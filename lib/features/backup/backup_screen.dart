import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/backup_platform.dart';
import '../../data/backup_service.dart';
import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/svg_icon.dart';
import '../orders/order.dart';
import 'backup_widgets.dart';
import 'export_screen.dart';
import 'import_excel_screen.dart';
import 'restore_screen.dart';

/// Membuat [BackupService] untuk HP ini (folder salinan dan kunci dari
/// [BackupPlatform]).
Future<BackupService> backupServiceFor(
  JastipRepository repo,
  BackupPlatform platform,
) async => BackupService(
  repo.store,
  kdfIterations: platform.kdfIterations,
  snapshotDir: await platform.snapshotDir(),
);

/// Teks "3 hari lalu" untuk status cadangan terakhir.
String ago(DateTime then, DateTime now) {
  final d = now.difference(then);
  if (d.inMinutes < 1) return 'Baru saja';
  if (d.inHours < 1) return '${d.inMinutes} menit lalu';
  if (d.inDays < 1) return '${d.inHours} jam lalu';
  return '${d.inDays} hari lalu';
}

/// Ada data tapi belum dicadangkan lebih dari 14 hari.
bool backupDue(JastipRepository repo, DateTime? last, DateTime now) =>
    repo.allOrders.isNotEmpty &&
    (last == null || now.difference(last).inDays > 14);

/// Cadangan data: simpan cadangan, pulihkan dari file, cadangan otomatis,
/// dan ekspor untuk dibaca. Dibuka dari Pengaturan.
class BackupScreen extends StatefulWidget {
  const BackupScreen({
    super.key,
    required this.repository,
    required this.platform,
    this.now = DateTime.now,
  });

  final JastipRepository repository;
  final BackupPlatform platform;
  final DateTime Function() now;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

enum _Stage { closed, options, ready }

class _BackupScreenState extends State<BackupScreen> {
  final _toast = ToastController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  DateTime? _last;
  bool _auto = true;
  _Stage _stage = _Stage.closed;
  bool _lock = true;
  bool _busy = false;
  String? _error;
  Uint8List? _bytes;
  String _fileName = '';

  JastipRepository get _repo => widget.repository;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  @override
  void dispose() {
    _toast.dispose();
    _pw.dispose();
    _pw2.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    final last = int.tryParse(
      await _repo.store.loadSetting('last_export_at') ?? '',
    );
    final auto = await _repo.store.loadSetting('auto_backup') != '0';
    if (!mounted) return;
    setState(() {
      _last = last == null ? null : DateTime.fromMillisecondsSinceEpoch(last);
      _auto = auto;
    });
  }

  void _openSheet() {
    _pw.clear();
    _pw2.clear();
    setState(() {
      _stage = _Stage.options;
      _error = null;
      _bytes = null;
    });
  }

  Future<void> _create() async {
    final lock = _lock;
    if (lock) {
      if (_pw.text.length < 4) {
        setState(() => _error = 'Kata sandi minimal 4 karakter.');
        return;
      }
      if (_pw.text != _pw2.text) {
        setState(() => _error = 'Kata sandi tidak sama.');
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final svc = await backupServiceFor(_repo, widget.platform);
      final bytes = await svc.create(password: lock ? _pw.text : null);
      final ext = lock ? 'jastip' : 'json.gz';
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _fileName = 'jastip-${fileStamp(widget.now())}.$ext';
        _stage = _Stage.ready;
        _busy = false;
      });
      _loadStatus();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Cadangan gagal dibuat. Coba lagi.';
      });
    }
  }

  Future<void> _share() async {
    final bytes = _bytes;
    if (bytes == null) return;
    try {
      await widget.platform.shareFile(bytes, _fileName);
    } catch (_) {
      _toast.show('Tidak bisa membuka lembar bagikan');
    }
  }

  Future<void> _saveLocal() async {
    final bytes = _bytes;
    if (bytes == null) return;
    try {
      if (await widget.platform.saveFile(bytes, _fileName)) {
        _toast.show('Cadangan disimpan');
      }
    } catch (_) {
      _toast.show('Tidak bisa menyimpan file');
    }
  }

  Future<void> _setAuto(bool v) async {
    setState(() => _auto = v);
    await _repo.store.saveSetting('auto_backup', v ? '1' : '0');
  }

  void _push(Widget page) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => page))
          .then((_) => _loadStatus());

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final orders = _repo.allOrders.length;
    final open = _stage != _Stage.closed;
    return PopScope(
      canPop: !open,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _stage = _Stage.closed);
      },
      child: Scaffold(
        body: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(16, top + 6, 16, 40 + bottom),
              children: [
                const BackupHeader('Cadangan data'),
                const SizedBox(height: 10),
                BackupCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TERAKHIR DICADANGKAN',
                        style: ui(
                          12,
                          weight: FontWeight.w800,
                          color: AppColors.ink2,
                          letterSpacingEm: .06,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _last == null
                            ? 'Belum pernah'
                            : ago(_last!, widget.now()),
                        style: ui(22, weight: FontWeight.w800),
                      ),
                      if (_last != null)
                        Text(
                          '${_last!.day} ${monthShort(_last!.month)} ${_last!.year}, '
                          '${_last!.hour.toString().padLeft(2, '0')}.${_last!.minute.toString().padLeft(2, '0')}',
                          style: AppText.bodySecondary,
                        ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Divider(height: 1, color: AppColors.line),
                      ),
                      Row(
                        children: [
                          _Stat('${_repo.events.length}', 'bazaar'),
                          _Stat('$orders', 'titipan'),
                          _Stat('${_costCount()}', 'biaya'),
                          _Stat('${_repo.accounts.length}', 'rekening'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                BigButton('Simpan cadangan', onTap: _openSheet),
                const SizedBox(height: 10),
                BigButton(
                  'Pulihkan dari file',
                  primary: false,
                  onTap: () => _push(
                    RestoreScreen(repository: _repo, platform: widget.platform),
                  ),
                ),
                const SectionTitleText('Lainnya'),
                BackupCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _Row(
                        title: 'Cadangan otomatis mingguan',
                        body: 'Disimpan di HP ini, 3 terakhir',
                        trailing: SwitchBox(
                          on: _auto,
                          onChanged: _setAuto,
                          label: 'Cadangan otomatis mingguan',
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.line),
                      _Row(
                        title: 'Ekspor untuk dibaca',
                        body: 'Excel atau CSV, salinan baca-saja',
                        trailing: const SvgIcon(
                          Icons24.chevronRight,
                          size: 20,
                          color: AppColors.ink,
                          weight: IconWeight.strong,
                        ),
                        onTap: () => _push(
                          ExportScreen(
                            repository: _repo,
                            platform: widget.platform,
                            now: widget.now,
                          ),
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.line),
                      _Row(
                        title: 'Impor dari Excel',
                        body: 'Masukkan catatan lama dari file .xlsx',
                        trailing: const SvgIcon(
                          Icons24.chevronRight,
                          size: 20,
                          color: AppColors.ink,
                          weight: IconWeight.strong,
                        ),
                        onTap: () => _push(
                          ImportExcelScreen(
                            repository: _repo,
                            platform: widget.platform,
                            now: widget.now,
                          ),
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.line),
                      _Row(
                        title: 'Sinkron Google Drive',
                        body: 'Cadangan otomatis ke Drive',
                        dim: true,
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.chip,
                            borderRadius: BorderRadius.circular(AppRadius.chip),
                          ),
                          child: Text(
                            'Segera',
                            style: ui(12, weight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AppSheet(
              open: open,
              onClose: () => setState(() => _stage = _Stage.closed),
              child: open ? _sheet() : null,
            ),
            AppToast(controller: _toast, bottom: 40),
          ],
        ),
      ),
    );
  }

  int _costCount() =>
      _repo.events.fold(0, (s, e) => s + _repo.costsOf(e.id).length);

  Widget _sheet() {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final ready = _stage == _Stage.ready;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ready ? 'Cadangan siap' : 'Simpan cadangan',
            style: ui(22, weight: FontWeight.w800, letterSpacingEm: -.02),
          ),
          const SizedBox(height: 14),
          if (ready) ...[
            BackupCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_fileName, style: mono(13.5, weight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    '${_size(_bytes!.length)}. ${_repo.allOrders.length} titipan, '
                    '${_repo.events.length} bazaar, ${_costCount()} biaya, '
                    '${_repo.accounts.length} rekening.',
                    style: AppText.bodySecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            BigButton('Simpan ke HP', onTap: _saveLocal),
            const SizedBox(height: 10),
            BigButton('Bagikan', primary: false, onTap: _share),
            const SizedBox(height: 10),
            BigButton(
              'Selesai',
              primary: false,
              onTap: () => setState(() => _stage = _Stage.closed),
            ),
          ] else ...[
            BackupCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Kunci dengan kata sandi',
                          style: ui(15, weight: FontWeight.w800),
                        ),
                      ),
                      SwitchBox(
                        on: _lock,
                        onChanged: (v) => setState(() {
                          _lock = v;
                          _error = null;
                        }),
                        label: 'Kunci dengan kata sandi',
                      ),
                    ],
                  ),
                  if (_lock) ...[
                    const SizedBox(height: 8),
                    PasswordField(
                      controller: _pw,
                      hint: 'Kata sandi',
                      onChanged: (_) => setState(() => _error = null),
                    ),
                    const SizedBox(height: 8),
                    PasswordField(
                      controller: _pw2,
                      hint: 'Ulangi kata sandi',
                      error: _error,
                      onChanged: (_) => setState(() => _error = null),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Jangan sampai lupa. Kata sandi tidak bisa dipulihkan.',
                      style: AppText.bodySecondary,
                    ),
                  ] else if (_error != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _error!,
                      style: ui(
                        13,
                        color: AppColors.danger,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            BigButton('Buat cadangan', onTap: _create, busy: _busy),
          ],
        ],
      ),
    );
  }

  String _size(int n) =>
      n < 1024 ? '$n B' : '${(n / 1024).toStringAsFixed(n < 10240 ? 1 : 0)} KB';
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(value, style: mono(20, weight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(label, style: ui(12, color: AppColors.ink2)),
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.body,
    required this.trailing,
    this.onTap,
    this.dim = false,
  });
  final String title;
  final String body;
  final Widget trailing;
  final VoidCallback? onTap;
  final bool dim;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    semanticLabel: onTap == null ? null : title,
    child: Opacity(
      opacity: dim ? .75 : 1,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ui(15, weight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(body, style: ui(13, color: AppColors.ink2)),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    ),
  );
}

/// Judul kelompok huruf kapital kecil.
class SectionTitleText extends StatelessWidget {
  const SectionTitleText(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
    child: Text(
      text.toUpperCase(),
      style: ui(
        12,
        weight: FontWeight.w800,
        color: AppColors.ink2,
        letterSpacingEm: .1,
      ),
    ),
  );
}
