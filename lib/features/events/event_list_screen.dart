import 'package:material_ui/material_ui.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../data/backup_platform.dart';
import '../../data/contacts_source.dart';
import '../../data/uid.dart';
import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/svg_icon.dart';
import '../backup/backup_screen.dart' show backupDue;
import '../backup/restore_screen.dart';
import '../orders/format.dart';
import '../orders/order.dart';
import '../orders/order_list_screen.dart';
import '../settings/settings_screen.dart';
import 'widgets/event_cards.dart';
import 'widgets/new_event_sheet.dart';

/// Daftar bazaar (layar 1 opsi A, layar awal): total fee, cari, kelompok
/// Sedang berlangsung / Akan datang / Selesai, dan tombol Bazaar baru.
class EventListScreen extends StatefulWidget {
  const EventListScreen({
    super.key,
    required this.repository,
    this.contacts = const DeviceContactsSource(),
    this.now = DateTime.now,
    this.launcher = launchUrl,
    this.backupPlatform = const DeviceBackupPlatform(),
  });

  final JastipRepository repository;
  final ContactsSource contacts;

  /// Folder, bagikan file, dan pemilih file untuk cadangan (diganti di test).
  final BackupPlatform backupPlatform;
  final Future<bool> Function(Uri uri, {LaunchMode mode}) launcher;

  /// Penyedia waktu sekarang; diganti di test.
  final DateTime Function() now;

  @override
  State<EventListScreen> createState() => _EventListScreenState();
}

class _EventListScreenState extends State<EventListScreen> {
  final _toast = ToastController();
  final _search = TextEditingController();
  bool _sheetOpen = false;
  DateTime? _lastBackup;

  JastipRepository get _repo => widget.repository;

  @override
  void initState() {
    super.initState();
    _loadLastBackup();
  }

  Future<void> _loadLastBackup() async {
    final ms = int.tryParse(
      await _repo.store.loadSetting('last_export_at') ?? '',
    );
    if (!mounted) return;
    setState(
      () => _lastBackup = ms == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(ms),
    );
  }

  /// Titik kuning di gear: ada data tapi belum dicadangkan lebih dari 14 hari.
  bool _backupDue(DateTime today) => backupDue(_repo, _lastBackup, today);

  void _openSettings() => Navigator.of(context)
      .push(
        MaterialPageRoute<void>(
          builder: (_) => SettingsScreen(
            repository: _repo,
            platform: widget.backupPlatform,
            now: widget.now,
          ),
        ),
      )
      .then((_) => _loadLastBackup());

  void _openRestore() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          RestoreScreen(repository: _repo, platform: widget.backupPlatform),
    ),
  );

  @override
  void dispose() {
    _toast.dispose();
    _search.dispose();
    super.dispose();
  }

  void _openEvent(JastipEvent e) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderListScreen(
          repository: _repo,
          event: e,
          contacts: widget.contacts,
          launcher: widget.launcher,
        ),
      ),
    );
  }

  Future<void> _create(
    String name,
    String organizer,
    DateTime start,
    DateTime end,
  ) async {
    final e = JastipEvent(
      id: newUid(),
      name: name,
      organizer: organizer,
      start: start,
      endDate: end,
    );
    await _repo.saveEvent(e);
    setState(() => _sheetOpen = false);
    _toast.show('$name ditambahkan');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_repo, _search]),
      builder: (context, _) {
        final today = widget.now();
        final q = _search.text.toLowerCase().trim();
        final all = _repo.events;
        final shown = [
          for (final e in all)
            if (q.isEmpty ||
                '${e.name} ${e.organizer}'.toLowerCase().contains(q))
              e,
        ];

        List<JastipEvent> phase(EventPhase p) => [
          for (final e in shown)
            if (e.phaseOn(today) == p) e,
        ];
        final live = phase(EventPhase.live)
          ..sort((a, b) => a.start.compareTo(b.start));
        final upcoming = phase(EventPhase.upcoming)
          ..sort((a, b) => a.start.compareTo(b.start));
        final done = phase(EventPhase.done)
          ..sort((a, b) => b.start.compareTo(a.start));

        final totalFee = _repo.allOrders
            .where((o) => o.status == OrderStatus.dibeli)
            .fold<int>(0, (s, o) => s + o.fee);
        final bottom = MediaQuery.paddingOf(context).bottom;

        return PopScope(
          canPop: !_sheetOpen,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(() => _sheetOpen = false);
          },
          child: Scaffold(
            body: Stack(
              children: [
                Column(
                  children: [
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 10, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Bazaar',
                                    style: ui(
                                      32,
                                      weight: FontWeight.w800,
                                      letterSpacingEm: -.03,
                                      height: 1,
                                    ),
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Total fee',
                                      style: ui(13, color: AppColors.ink2),
                                    ),
                                    Text(
                                      rp(totalFee),
                                      style: mono(17, weight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 6),
                                PressScale(
                                  onTap: _openSettings,
                                  semanticLabel: 'Pengaturan',
                                  child: SizedBox(
                                    width: 44,
                                    height: 38,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        const SvgIcon(
                                          Icons24.settings,
                                          size: 24,
                                          color: AppColors.ink,
                                        ),
                                        if (_backupDue(today))
                                          Positioned(
                                            right: 6,
                                            top: 3,
                                            child: Container(
                                              key: const ValueKey(
                                                'backup-reminder',
                                              ),
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: AppColors.kosong,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: AppColors.surface,
                                                  width: 2,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: _SearchBox(controller: _search),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: all.isEmpty
                          ? _Empty(
                              'Belum ada bazaar. Ketuk "Bazaar baru" untuk mulai mencatat titipan.',
                              action: _RestoreButton(onTap: _openRestore),
                            )
                          : shown.isEmpty
                          ? const _Empty('Tidak ada bazaar yang cocok.')
                          : ListView(
                              padding: EdgeInsets.fromLTRB(
                                16,
                                4,
                                16,
                                120 + bottom,
                              ),
                              children: [
                                if (live.isNotEmpty) ...[
                                  const SectionTitle(
                                    'Sedang berlangsung',
                                    first: true,
                                  ),
                                  for (final e in live) ...[
                                    LiveEventCard(
                                      event: e,
                                      orders: _repo.ordersOf(e.id),
                                      today: today,
                                      onTap: () => _openEvent(e),
                                    ),
                                    const SizedBox(height: AppSpace.x5),
                                  ],
                                ],
                                if (upcoming.isNotEmpty) ...[
                                  SectionTitle(
                                    'Akan datang',
                                    first: live.isEmpty,
                                  ),
                                  for (final e in upcoming) ...[
                                    EventRowCard(
                                      event: e,
                                      subtitle: _subtitle(e),
                                      trailing: DaysBadge(
                                        'H-${e.daysUntil(today)}',
                                      ),
                                      onTap: () => _openEvent(e),
                                    ),
                                    const SizedBox(height: AppSpace.x5),
                                  ],
                                ],
                                if (done.isNotEmpty) ...[
                                  SectionTitle(
                                    'Selesai',
                                    first: live.isEmpty && upcoming.isEmpty,
                                  ),
                                  for (final e in done) ...[
                                    EventRowCard(
                                      event: e,
                                      subtitle: _doneSubtitle(e),
                                      trailing: FeeLabel(_feeOf(e)),
                                      onTap: () => _openEvent(e),
                                    ),
                                    const SizedBox(height: AppSpace.x5),
                                  ],
                                ],
                              ],
                            ),
                    ),
                  ],
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 28 + (bottom > 0 ? bottom - 12 : 0),
                  child: PressScale(
                    onTap: () => setState(() => _sheetOpen = true),
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.brand,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SvgIcon(
                            Icons24.add,
                            size: 20,
                            color: Color(0xFFFFFFFF),
                            strokeWidth: 2.8,
                          ),
                          const SizedBox(width: AppSpace.x5),
                          Text(
                            'Bazaar baru',
                            style: ui(
                              16,
                              weight: FontWeight.w800,
                              color: const Color(0xFFFFFFFF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                AppSheet(
                  open: _sheetOpen,
                  onClose: () => setState(() => _sheetOpen = false),
                  child: _sheetOpen
                      ? NewEventSheet(today: today, onSave: _create)
                      : null,
                ),
                AppToast(controller: _toast, bottom: 100),
              ],
            ),
          ),
        );
      },
    );
  }

  int _feeOf(JastipEvent e) => _repo
      .ordersOf(e.id)
      .where((o) => o.status == OrderStatus.dibeli)
      .fold<int>(0, (s, o) => s + o.fee);

  String _subtitle(JastipEvent e) {
    final n = _repo.ordersOf(e.id).length;
    return n == 0 ? 'Belum ada titipan' : '$n titipan';
  }

  String _doneSubtitle(JastipEvent e) {
    final os = _repo.ordersOf(e.id);
    if (os.isEmpty) return 'Belum ada titipan';
    return '${os.length} titipan · ${os.where((o) => o.status == OrderStatus.dibeli).length} dibeli';
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSize.input + 2,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.tag,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.box),
      ),
      child: Row(
        children: [
          const SvgIcon(
            Icons24.search,
            size: 18,
            color: AppColors.ink2,
            strokeWidth: 2.2,
          ),
          const SizedBox(width: AppSpace.x5),
          Expanded(
            child: Semantics(
              label: 'Cari bazaar',
              child: TextField(
                controller: controller,
                style: ui(15),
                cursorColor: AppColors.ink,
                decoration: InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.only(left: 2),
                  hintText: 'Cari bazaar atau penyelenggara',
                  hintStyle: ui(15, color: AppColors.hint),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RestoreButton extends StatelessWidget {
  const _RestoreButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    semanticLabel: 'Pulihkan dari cadangan',
    child: Container(
      height: AppSize.buttonSecondary,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.ink, width: AppSize.line),
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
      child: Text(
        'Pulihkan dari cadangan',
        style: ui(16, weight: FontWeight.w800),
      ),
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty(this.text, {this.action});
  final String text;

  /// Tombol di bawah teks (mis. Pulihkan dari cadangan).
  final Widget? action;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(36, 40, 36, 0),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: ui(14, color: AppColors.ink2, height: 1.5),
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    ),
  );
}
