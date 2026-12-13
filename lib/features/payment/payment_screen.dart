import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/contacts_source.dart';
import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/main_tab_bar.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/svg_icon.dart';
import '../orders/format.dart';
import '../orders/order.dart';
import '../shop/shop_nav.dart';
import 'accounts_screen.dart';
import 'payment_message.dart';

enum _Tab { wait, unsent, paid }

/// Pembayaran barang yang Ada, sebelum dibeli (papan C3).
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.repository,
    required this.event,
    this.contacts = const DeviceContactsSource(),
    this.launcher = launchUrl,
    this.now = DateTime.now,
  });

  final JastipRepository repository;
  final JastipEvent event;
  final ContactsSource contacts;
  final Future<bool> Function(Uri uri, {LaunchMode mode}) launcher;
  final DateTime Function() now;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _toast = ToastController();
  _Tab _tab = _Tab.wait;

  JastipRepository get _repo => widget.repository;

  @override
  void dispose() {
    _toast.dispose();
    super.dispose();
  }

  Future<void> _remind(Order o) async {
    final number = waNumber(o.wa);
    if (number.isEmpty) {
      _toast.show('Nomor WA ${o.customer} belum ada');
      return;
    }
    final ok = await widget.launcher(
      Uri.parse(
        'https://wa.me/$number?text=${Uri.encodeComponent(buildReminderMessage(o))}',
      ),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) _toast.show('WhatsApp tidak bisa dibuka');
  }

  void _setPaid(Order o, bool paid) {
    final prev = o;
    _repo.saveOrder(o.copyWith(paid: paid));
    _toast.show(
      paid
          ? '${o.customer} ditandai sudah transfer'
          : 'Dikembalikan ke menunggu transfer',
      onUndo: paid ? () => _repo.saveOrder(prev) : null,
    );
  }

  String _sentText(Order o) {
    final t = o.infoSentAt;
    if (t == null) {
      return 'Barang ada. Pelanggan belum dikabari harga dan rekening.';
    }
    final hm =
        '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';
    final n = widget.now();
    final sameDay = t.year == n.year && t.month == n.month && t.day == n.day;
    final prefix = o.paid ? 'Transfer masuk' : 'Dikirim';
    if (sameDay) return '$prefix $hm';
    return '$prefix ${t.day} ${monthShort(t.month)} $hm';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final all = [
          for (final o in _repo.ordersOf(widget.event.id))
            if (o.status == OrderStatus.tersedia) o,
        ];
        final wait = [
          for (final o in all)
            if (o.awaitingPayment) o,
        ];
        final unsent = [
          for (final o in all)
            if (o.infoUnsent) o,
        ];
        final paid = [
          for (final o in all)
            if (o.paidWaiting) o,
        ];
        final shown = switch (_tab) {
          _Tab.wait => wait,
          _Tab.unsent => unsent,
          _Tab.paid => paid,
        };
        final left = wait.fold<int>(0, (s, o) => s + o.price + o.fee);
        final top = MediaQuery.paddingOf(context).top;
        final bottom = MediaQuery.paddingOf(context).bottom;
        return Scaffold(
          body: Stack(
            children: [
              Column(
                children: [
                  Container(
                    padding: EdgeInsets.fromLTRB(16, top + 6, 16, 12),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.line)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            PressScale(
                              onTap: () => Navigator.of(context).maybePop(),
                              semanticLabel: 'Kembali',
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: SvgIcon(
                                    Icons24.back,
                                    size: 24,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pembayaran',
                                    style: ui(
                                      20,
                                      weight: FontWeight.w800,
                                      letterSpacingEm: -.02,
                                    ),
                                  ),
                                  Text(
                                    'Barang yang ada, sebelum dibeli',
                                    style: AppText.bodySecondary,
                                  ),
                                ],
                              ),
                            ),
                            PressScale(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      AccountsScreen(repository: _repo),
                                ),
                              ),
                              child: Container(
                                height: 40,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.chip,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Rekening',
                                  style: ui(12.5, weight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final (tab, label, n) in [
                                (_Tab.wait, 'Menunggu transfer', wait.length),
                                (_Tab.unsent, 'Belum dikirim', unsent.length),
                                (_Tab.paid, 'Sudah bayar', paid.length),
                              ]) ...[
                                PressScale(
                                  onTap: () => setState(() => _tab = tab),
                                  child: Container(
                                    height: 34,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _tab == tab
                                          ? AppColors.ink
                                          : AppColors.tag,
                                      border: _tab == tab
                                          ? null
                                          : Border.all(color: AppColors.line),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Center(
                                      widthFactor: 1,
                                      child: Text.rich(
                                        TextSpan(
                                          text: '$label ',
                                          children: [
                                            TextSpan(
                                              text: '$n',
                                              style: mono(
                                                13,
                                                weight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                        style: ui(
                                          13,
                                          weight: FontWeight.w700,
                                          color: _tab == tab
                                              ? const Color(0xFFFFFFFF)
                                              : AppColors.label,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpace.x3),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottom),
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warnBg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  wait.isEmpty
                                      ? 'Semua sudah transfer'
                                      : '${wait.length} pelanggan belum transfer',
                                  style: ui(
                                    13.5,
                                    weight: FontWeight.w700,
                                    color: AppColors.kosongInk,
                                  ),
                                ),
                              ),
                              if (left > 0)
                                Text(
                                  rp(left),
                                  style: mono(14, color: AppColors.kosongInk),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpace.x4),
                        if (shown.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 36,
                            ),
                            child: Text(
                              'Tidak ada barang di bagian ini.',
                              textAlign: TextAlign.center,
                              style: AppText.bodySecondary,
                            ),
                          ),
                        for (final o in shown) ...[
                          _PayCard(
                            order: o,
                            info: _sentText(o),
                            tab: _tab,
                            onRemind: () => _remind(o),
                            onPaid: () => _setPaid(o, true),
                            onUndo: () => _setPaid(o, false),
                            onSend: () => openSendInfo(
                              context,
                              repository: _repo,
                              orderId: o.id,
                              event: widget.event,
                              contacts: widget.contacts,
                              launcher: widget.launcher,
                              replaceWithPayment: false,
                            ),
                            onShop: () => switchTab(
                              context,
                              from: MainTab.orders,
                              to: MainTab.shop,
                              repository: _repo,
                              event: widget.event,
                              contacts: widget.contacts,
                              launcher: widget.launcher,
                            ),
                          ),
                          const SizedBox(height: AppSpace.x4),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              AppToast(controller: _toast),
            ],
          ),
        );
      },
    );
  }
}

class _PayCard extends StatelessWidget {
  const _PayCard({
    required this.order,
    required this.info,
    required this.tab,
    required this.onRemind,
    required this.onPaid,
    required this.onUndo,
    required this.onSend,
    required this.onShop,
  });

  final Order order;
  final String info;
  final _Tab tab;
  final VoidCallback onRemind;
  final VoidCallback onPaid;
  final VoidCallback onUndo;
  final VoidCallback onSend;
  final VoidCallback onShop;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final (tag, tagBg, tagFg) = switch (tab) {
      _Tab.wait => ('Menunggu', AppColors.warnBg, const Color(0xFF7A5300)),
      _Tab.unsent => ('Belum dikirim', AppColors.knownBg, AppColors.knownInk),
      _Tab.paid => (
        'Sudah bayar',
        const Color(0xFFE2F4EC),
        const Color(0xFF0A6B46),
      ),
    };
    final sub = [if (o.variant.isNotEmpty) o.variant, o.customer].join(' · ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.tag,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(o.brand.toUpperCase(), style: AppText.brand),
                    Text(o.name, style: ui(16, weight: FontWeight.w800)),
                    Text(sub, style: AppText.meta),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    o.price > 0 ? rp(o.price + o.fee) : 'Harga belum',
                    style: mono(15, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    decoration: BoxDecoration(
                      color: tagBg,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        tag.toUpperCase(),
                        style: ui(
                          11,
                          weight: FontWeight.w800,
                          color: tagFg,
                          letterSpacingEm: .04,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(info, style: AppText.meta),
          const SizedBox(height: 10),
          switch (tab) {
            _Tab.wait => Row(
              children: [
                Expanded(
                  flex: 10,
                  child: _Act(
                    'Ingatkan',
                    onRemind,
                    AppColors.tag,
                    AppColors.ink,
                    border: true,
                  ),
                ),
                const SizedBox(width: AppSpace.x4),
                Expanded(
                  flex: 13,
                  child: _Act(
                    'Sudah transfer',
                    onPaid,
                    AppColors.beli,
                    const Color(0xFFFFFFFF),
                  ),
                ),
              ],
            ),
            _Tab.unsent => _Act(
              'Kirim info harga dan transfer',
              onSend,
              AppColors.ink,
              const Color(0xFFFFFFFF),
            ),
            _Tab.paid => Row(
              children: [
                Expanded(
                  flex: 10,
                  child: _Act(
                    'Urungkan',
                    onUndo,
                    AppColors.tag,
                    AppColors.ink,
                    border: true,
                  ),
                ),
                const SizedBox(width: AppSpace.x4),
                Expanded(
                  flex: 13,
                  child: _Act(
                    'Beli di Mode belanja',
                    onShop,
                    AppColors.ink,
                    const Color(0xFFFFFFFF),
                  ),
                ),
              ],
            ),
          },
        ],
      ),
    );
  }
}

class _Act extends StatelessWidget {
  const _Act(this.label, this.onTap, this.bg, this.fg, {this.border = false});
  final String label;
  final VoidCallback onTap;
  final Color bg;
  final Color fg;
  final bool border;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    child: Container(
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        border: border ? Border.all(color: AppColors.line) : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: ui(14, weight: FontWeight.w800, color: fg),
      ),
    ),
  );
}
