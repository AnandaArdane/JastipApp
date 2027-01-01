import 'package:material_ui/material_ui.dart';

import '../../data/backup_platform.dart';
import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/svg_icon.dart';
import '../backup/backup_screen.dart';
import '../payment/accounts_screen.dart';
import 'receipt_title_screen.dart';

/// Pengaturan: judul struk, rekening transfer, dan cadangan data. Dibuka dari
/// ikon gear di Daftar bazaar.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.repository,
    required this.platform,
    this.now = DateTime.now,
  });

  final JastipRepository repository;
  final BackupPlatform platform;
  final DateTime Function() now;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _toast = ToastController();
  DateTime? _lastBackup;
  bool _loaded = false;

  JastipRepository get _repo => widget.repository;

  @override
  void initState() {
    super.initState();
    _loadLastBackup();
  }

  @override
  void dispose() {
    _toast.dispose();
    super.dispose();
  }

  Future<void> _loadLastBackup() async {
    final ms = int.tryParse(
      await _repo.store.loadSetting('last_export_at') ?? '',
    );
    if (!mounted) return;
    setState(() {
      _lastBackup = ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
      _loaded = true;
    });
  }

  Future<T?> _push<T>(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<T>(builder: (_) => page));

  Future<void> _editTitle() async {
    final saved = await _push<bool>(
      ReceiptTitleScreen(repository: _repo, now: widget.now),
    );
    if (saved != true || !mounted) return;
    _toast.show(
      _repo.receiptTitle.isEmpty
          ? 'Struk dikirim tanpa judul'
          : 'Judul struk disimpan',
    );
  }

  Future<void> _openBackup() async {
    await _push<void>(
      BackupScreen(
        repository: _repo,
        platform: widget.platform,
        now: widget.now,
      ),
    );
    await _loadLastBackup();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _repo,
    builder: (context, _) {
      final pad = MediaQuery.paddingOf(context);
      final now = widget.now();
      final account = _repo.defaultAccount;
      final last = _lastBackup;
      return Scaffold(
        body: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                pad.top + 10,
                16,
                28 + pad.bottom,
              ),
              children: [
                const ScreenHeader(
                  title: 'Pengaturan',
                  subtitle: 'Berlaku untuk semua bazaar',
                ),
                const SizedBox(height: 24),
                const SettingsSection('Pesan WA'),
                const SizedBox(height: 10),
                _Card([
                  _Row(
                    title: 'Judul struk',
                    value: _repo.receiptTitle.isEmpty
                        ? 'Tanpa judul'
                        : _repo.receiptTitle.toUpperCase(),
                    onTap: _editTitle,
                  ),
                  _Row(
                    title: 'Rekening transfer',
                    value: account == null
                        ? 'Belum ada rekening'
                        : '${account.bank} ${account.number}',
                    onTap: () => _push<void>(AccountsScreen(repository: _repo)),
                  ),
                ]),
                const SizedBox(height: 24),
                const SettingsSection('Data'),
                const SizedBox(height: 10),
                _Card([
                  _Row(
                    title: 'Cadangan data',
                    value: !_loaded
                        ? ''
                        : last == null
                        ? 'Belum pernah dicadangkan'
                        : 'Terakhir ${ago(last, now).toLowerCase()}',
                    badge: _loaded && backupDue(_repo, last, now)
                        ? 'Perlu dicadangkan'
                        : null,
                    onTap: _openBackup,
                  ),
                ]),
                const SizedBox(height: 24),
                const SettingsSection('Tentang'),
                const SizedBox(height: 10),
                _Card([
                  _Row(
                    title: 'Lisensi',
                    value: 'Ikon dan font yang dipakai',
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'Catatan Jastip',
                    ),
                  ),
                ]),
              ],
            ),
            AppToast(controller: _toast),
          ],
        ),
      );
    },
  );
}

/// Penanda emas kecil di depan judul bagian.
class _GoldTick extends StatelessWidget {
  const _GoldTick();

  @override
  Widget build(BuildContext context) => Container(
    width: 4,
    height: 13,
    margin: const EdgeInsets.only(right: 7),
    decoration: BoxDecoration(
      color: AppColors.brand,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}

/// Judul bagian huruf kapital kecil di layar pengaturan.
class SettingsSection extends StatelessWidget {
  const SettingsSection(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Row(
      children: [
        const _GoldTick(),
        Text(
          text.toUpperCase(),
          style: ui(
            12,
            weight: FontWeight.w800,
            color: AppColors.main,
            letterSpacingEm: .1,
          ),
        ),
      ],
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card(this.rows);
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    padding: const EdgeInsets.all(1),
    decoration: BoxDecoration(
      color: AppColors.tag,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    foregroundDecoration: BoxDecoration(
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Column(
      children: [
        for (final (i, row) in rows.indexed)
          i == 0
              ? row
              : DecoratedBox(
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.rowLine)),
                  ),
                  child: row,
                ),
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.value,
    required this.onTap,
    this.badge,
  });
  final String title;
  final String value;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: ui(15, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ui(12.5, color: AppColors.ink2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (badge != null) ...[
            Container(
              height: 26,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.warnBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge!,
                style: ui(
                  11.5,
                  weight: FontWeight.w800,
                  color: const Color(0xFF7A5600),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          const SvgIcon(
            Icons24.chevronRight,
            size: 18,
            color: AppColors.ink2,
            weight: IconWeight.strong,
          ),
        ],
      ),
    ),
  );
}
