import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../data/backup_platform.dart';
import '../../data/backup_service.dart';
import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/svg_icon.dart';
import 'backup_screen.dart';
import 'backup_widgets.dart';

enum _Step { pick, password, preview, done, problem }

/// Pulihkan dari file: pilih file, (kata sandi), pratinjau, pilih Gabung atau
/// Ganti semua, hasil dan Urungkan. Data tidak berubah sebelum tombol Pulihkan.
class RestoreScreen extends StatefulWidget {
  const RestoreScreen({
    super.key,
    required this.repository,
    required this.platform,
  });

  final JastipRepository repository;
  final BackupPlatform platform;

  @override
  State<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<RestoreScreen> {
  final _toast = ToastController();
  final _pw = TextEditingController();
  _Step _step = _Step.pick;
  bool _busy = false;
  String _fileName = '';
  Uint8List? _bytes;
  BackupPreview? _preview;
  RestoreMode _mode = RestoreMode.gabung;
  RestoreResult? _result;
  BackupProblem? _problem;
  String? _pwError;
  bool _undone = false;

  JastipRepository get _repo => widget.repository;

  @override
  void dispose() {
    _toast.dispose();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final f = await widget.platform.pickFile();
    if (f == null) return;
    _fileName = f.name;
    _bytes = f.bytes;
    _pw.clear();
    _pwError = null;
    await _load(null);
  }

  Future<void> _load(String? password) async {
    setState(() => _busy = true);
    try {
      final svc = await backupServiceFor(_repo, widget.platform);
      final p = await svc.read(_bytes!, password: password);
      if (!mounted) return;
      setState(() {
        _preview = p;
        _step = _Step.preview;
        _busy = false;
      });
    } on BackupException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (e.problem == BackupProblem.needsPassword) {
          _step = _Step.password;
        } else if (e.problem == BackupProblem.wrongPassword) {
          _step = _Step.password;
          _pwError = 'Kata sandi salah.';
        } else {
          _problem = e.problem;
          _step = _Step.problem;
        }
      });
    }
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    try {
      final svc = await backupServiceFor(_repo, widget.platform);
      final r = await svc.restore(_preview!, _mode);
      await _repo.load();
      if (!mounted) return;
      setState(() {
        _result = r;
        _step = _Step.done;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = BackupProblem.corrupt;
        _step = _Step.problem;
      });
    }
  }

  Future<void> _undo() async {
    final svc = await backupServiceFor(_repo, widget.platform);
    try {
      await svc.undo();
      await _repo.load();
      if (mounted) setState(() => _undone = true);
      _toast.show('Pemulihan diurungkan');
    } catch (_) {
      _toast.show('Salinan sebelumnya tidak ditemukan');
    }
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
              const BackupHeader('Pulihkan data'),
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
        child: Text(
          'Pilih file cadangan (.json.gz atau .jastip) dari Files, Drive, atau WhatsApp. '
          'Belum ada yang berubah sampai kamu menekan Pulihkan.',
          style: AppText.bodySecondary,
        ),
      ),
      const SizedBox(height: 14),
      BigButton('Pilih file', onTap: _pick, busy: _busy),
    ],
    _Step.password => [
      _fileCard(),
      const SizedBox(height: 12),
      BackupCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('File ini dikunci', style: ui(15, weight: FontWeight.w800)),
            const SizedBox(height: 8),
            PasswordField(
              controller: _pw,
              hint: 'Masukkan kata sandi',
              error: _pwError,
              onChanged: (_) => setState(() => _pwError = null),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      BigButton('Buka file', busy: _busy, onTap: () => _load(_pw.text)),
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
            Text(_problemTitle(), style: ui(16, weight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              '${_problemBody()} Data di HP tidak diubah.',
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

  String _problemTitle() => switch (_problem) {
    BackupProblem.newer => 'File dari versi aplikasi yang lebih baru',
    BackupProblem.corrupt => 'Isi file rusak atau tidak lengkap',
    _ => 'File ini tidak bisa dibaca',
  };

  String _problemBody() => switch (_problem) {
    BackupProblem.newer => 'Perbarui aplikasi dulu, lalu coba lagi.',
    BackupProblem.corrupt => 'Coba unduh atau kirim ulang file cadangannya.',
    _ => 'Bukan file cadangan Catatan Jastip.',
  };

  Widget _fileCard() => BackupCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_fileName, style: mono(13, weight: FontWeight.w600)),
        if (_preview != null) ...[
          const SizedBox(height: 4),
          Text(
            'Dicadangkan ${_preview!.exportedAt.toLocal().day} '
            '${_mon(_preview!.exportedAt.toLocal().month)} ${_preview!.exportedAt.toLocal().year}. '
            'Format cocok, versi ${_preview!.schemaVersion}.',
            style: AppText.bodySecondary,
          ),
        ],
      ],
    ),
  );

  String _mon(int m) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ][m - 1];

  List<Widget> _previewBody() {
    final c = _preview!.counts;
    final localCosts = _repo.events.fold<int>(
      0,
      (s, e) => s + _repo.costsOf(e.id).length,
    );
    Widget row(String l, int file, int here) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(l, style: ui(14, color: AppColors.label)),
          ),
          SizedBox(
            width: 70,
            child: Text(
              '$file',
              textAlign: TextAlign.right,
              style: mono(14, weight: FontWeight.w600),
            ),
          ),
          SizedBox(
            width: 80,
            child: Text(
              '$here',
              textAlign: TextAlign.right,
              style: mono(14, weight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    return [
      _fileCard(),
      const SizedBox(height: 12),
      BackupCard(
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(child: SectionLabel('Isi')),
                const SizedBox(
                  width: 70,
                  child: SectionLabel('Di file', right: true),
                ),
                const SizedBox(
                  width: 80,
                  child: SectionLabel('Di HP ini', right: true),
                ),
              ],
            ),
            row('Bazaar', c['events']!, _repo.events.length),
            row('Titipan', c['orders']!, _repo.allOrders.length),
            row('Biaya', c['event_costs']!, localCosts),
            row('Pelanggan', c['customers']!, _repo.customers.length),
          ],
        ),
      ),
      const SizedBox(height: 12),
      ChoiceCard(
        title: 'Gabung',
        badge: 'Disarankan',
        body: 'Data di HP tetap ada. Yang belum ada ditambah. Kalau beda, dipakai yang terakhir diubah.',
        selected: _mode == RestoreMode.gabung,
        onTap: () => setState(() => _mode = RestoreMode.gabung),
      ),
      const SizedBox(height: 10),
      ChoiceCard(
        title: 'Ganti semua',
        body: 'Hapus data di HP, pakai isi file. Salinan data sekarang disimpan dulu.',
        selected: _mode == RestoreMode.ganti,
        onTap: () => setState(() => _mode = RestoreMode.ganti),
      ),
      const SizedBox(height: 16),
      BigButton('Pulihkan', onTap: _restore, busy: _busy),
    ];
  }

  List<Widget> _doneBody() {
    final s = _result!.stats;
    Widget row(String l, int n) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(l, style: ui(14, color: AppColors.label)),
          ),
          Text('$n', style: mono(14, weight: FontWeight.w600)),
        ],
      ),
    );
    final ganti = _result!.mode == RestoreMode.ganti;
    final o = s['orders']!;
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
          _undone ? 'Pemulihan diurungkan' : 'Data dipulihkan',
          style: ui(24, weight: FontWeight.w800, letterSpacingEm: -.02),
        ),
      ),
      const SizedBox(height: 16),
      BackupCard(
        child: Column(
          children: [
            if (ganti)
              row('Titipan dipulihkan', o.added)
            else ...[
              row('Titipan ditambah', o.added),
              row('Titipan diperbarui', o.updated),
              row('Tidak berubah', o.unchanged),
            ],
            row(
              ganti ? 'Bazaar dipulihkan' : 'Bazaar ditambah',
              s['events']!.added,
            ),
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
        BigButton('Urungkan pemulihan', primary: false, onTap: _undo),
      ],
    ];
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.right = false});
  final String text;
  final bool right;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    textAlign: right ? TextAlign.right : TextAlign.left,
    style: ui(
      12,
      weight: FontWeight.w800,
      color: AppColors.ink2,
      letterSpacingEm: .06,
    ),
  );
}
