import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/contacts_source.dart';
import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/main_tab_bar.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/svg_icon.dart';
import '../orders/format.dart';
import '../orders/order.dart';
import '../shop/shop_nav.dart';
import 'report_data.dart';
import 'widgets/cost_sheet.dart';

const _onDark = Color(0xFFBDB5A8);
const _white = Color(0xFFFFFFFF);

/// Laporan satu bazaar (layar 7 opsi A): fee jastip, total belanja, biaya
/// event, untung bersih, refund yang perlu diberesin, rekap per brand, dan fee
/// per bazaar.
class ReportScreen extends StatefulWidget {
  const ReportScreen({
    super.key,
    required this.repository,
    required this.event,
    this.contacts = const DeviceContactsSource(),
    this.launcher = launchUrl,
  });

  final JastipRepository repository;
  final JastipEvent event;
  final ContactsSource contacts;
  final Future<bool> Function(Uri uri, {LaunchMode mode}) launcher;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _toast = ToastController();
  bool _costOpen = false;
  bool _allBrands = false;

  JastipRepository get _repo => widget.repository;

  @override
  void dispose() {
    _toast.dispose();
    super.dispose();
  }

  Future<void> _refundWa(Order o) async {
    final number = waNumber(o.wa);
    if (number.isEmpty) {
      _toast.show('Nomor WA ${o.customer} belum ada');
      return;
    }
    final text =
        'Halo ${o.customer}, mohon maaf ${o.name} (${o.size}) ${o.status == OrderStatus.batal ? 'dibatalkan' : 'kosong di bazaar'}. '
        'Uang ${rp(o.price + o.fee)} akan saya kembalikan ya.';
    final ok = await widget.launcher(
      Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(text)}'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) _toast.show('WhatsApp tidak bisa dibuka');
  }

  Future<void> _done(Order o) async {
    await _repo.saveOrder(o.copyWith(refunded: true));
    _toast.show('Refund ${o.customer} beres', onUndo: () => _repo.saveOrder(o));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final r = EventReport(
          _repo.ordersOf(widget.event.id),
          _repo.costsOf(widget.event.id),
        );
        final brands = r.brands;
        final shown = _allBrands ? brands : brands.take(3).toList();
        final bottomInset = MediaQuery.paddingOf(context).bottom;
        final top = MediaQuery.paddingOf(context).top;

        return PopScope(
          canPop: !_costOpen,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(() => _costOpen = false);
          },
          child: Scaffold(
            body: Stack(
              children: [
                ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    top + 10,
                    16,
                    AppSpace.listBottom + bottomInset,
                  ),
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
                          child: Text(
                            widget.event.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ui(
                              14,
                              weight: FontWeight.w700,
                              color: AppColors.ink2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Laporan',
                      style: ui(
                        32,
                        weight: FontWeight.w800,
                        letterSpacingEm: -.02,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _HeroCard(
                      fee: r.fee,
                      spend: r.spend,
                      count: r.bought.length,
                    ),
                    const SizedBox(height: 12),
                    _CostRow(
                      total: r.costTotal,
                      onTap: () => setState(() => _costOpen = true),
                    ),
                    const SizedBox(height: 8),
                    _NetRow(net: r.net),
                    if (r.refunds.isNotEmpty) ...[
                      const _Title('Perlu diberesin'),
                      for (final o in r.refunds) ...[
                        _RefundRow(
                          order: o,
                          onWa: () => _refundWa(o),
                          onDone: () => _done(o),
                        ),
                        const SizedBox(height: AppSpace.x4),
                      ],
                    ],
                    const _Title('Rekap per brand'),
                    if (brands.isEmpty)
                      Text(
                        'Belum ada barang yang dibeli.',
                        style: AppText.bodySecondary,
                      )
                    else
                      Container(
                        decoration: _cardDeco,
                        child: Column(
                          children: [
                            for (var i = 0; i < shown.length; i++)
                              _BrandRow(shown[i], last: i == shown.length - 1),
                          ],
                        ),
                      ),
                    if (brands.length > 3)
                      PressScale(
                        onTap: () => setState(() => _allBrands = !_allBrands),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          child: Text(
                            _allBrands
                                ? 'Ringkas'
                                : 'Lihat semua (${brands.length})',
                            style: ui(14, weight: FontWeight.w800),
                          ),
                        ),
                      ),
                    const _Title('Fee per bazaar'),
                    Container(
                      decoration: _cardDeco,
                      child: Column(
                        children: [
                          for (var i = 0; i < _repo.events.length; i++)
                            _EventFeeRow(
                              name: _repo.events[i].name,
                              fee: eventFee(_repo.ordersOf(_repo.events[i].id)),
                              current: _repo.events[i].id == widget.event.id,
                              last: i == _repo.events.length - 1,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: MainTabBar(
                    current: MainTab.report,
                    onTab: (t) => switchTab(
                      context,
                      from: MainTab.report,
                      to: t,
                      repository: _repo,
                      event: widget.event,
                      contacts: widget.contacts,
                      launcher: widget.launcher,
                    ),
                    onAdd: () => openNewOrder(
                      context,
                      repository: _repo,
                      event: widget.event,
                      contacts: widget.contacts,
                      onSaved: (o) => _toast.show('Titipan ${o.name} disimpan'),
                    ),
                  ),
                ),
                AppSheet(
                  open: _costOpen,
                  onClose: () => setState(() => _costOpen = false),
                  child: _costOpen
                      ? CostSheet(
                          costs: r.costItems,
                          onAdd: (label, amount) => _repo.saveCost(
                            EventCost(
                              eventId: widget.event.id,
                              label: label,
                              amount: amount,
                            ),
                          ),
                          onDelete: (c) {
                            _repo.deleteCost(c.id);
                            _toast.show(
                              'Biaya ${c.label} dihapus',
                              onUndo: () => _repo.saveCost(
                                EventCost(
                                  eventId: c.eventId,
                                  label: c.label,
                                  amount: c.amount,
                                ),
                              ),
                            );
                          },
                          onClose: () => setState(() => _costOpen = false),
                        )
                      : null,
                ),
                AppToast(controller: _toast),
              ],
            ),
          ),
        );
      },
    );
  }
}

final _cardDeco = BoxDecoration(
  color: AppColors.tag,
  border: Border.all(color: AppColors.line),
  borderRadius: BorderRadius.circular(AppRadius.card),
);

class _Title extends StatelessWidget {
  const _Title(this.text);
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

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.fee,
    required this.spend,
    required this.count,
  });
  final int fee;
  final int spend;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Fee jastip',
            style: ui(13, weight: FontWeight.w700, color: _onDark),
          ),
          const SizedBox(height: 4),
          Text(
            rp(fee),
            style: mono(
              32,
              weight: FontWeight.w600,
              color: const Color(0xFF7FE0AC),
            ),
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: const Color(0xFF3A3731)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total belanja · $count barang',
                style: ui(13, weight: FontWeight.w600, color: _onDark),
              ),
              Text(
                rp(spend),
                style: mono(15, weight: FontWeight.w600, color: _white),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CostRow extends StatelessWidget {
  const _CostRow({required this.total, required this.onTap});
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: _cardDeco,
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Biaya event',
                style: ui(15, weight: FontWeight.w700),
              ),
            ),
            Text(
              total == 0 ? 'Tambah' : '- ${rp(total)}',
              style: total == 0
                  ? ui(14, weight: FontWeight.w700, color: AppColors.ink2)
                  : mono(15, weight: FontWeight.w600, color: AppColors.danger),
            ),
            const SizedBox(width: 6),
            const SvgIcon(
              Icons24.chevronRight,
              size: 18,
              color: AppColors.ink3,
            ),
          ],
        ),
      ),
    );
  }
}

class _NetRow extends StatelessWidget {
  const _NetRow({required this.net});
  final int net;

  @override
  Widget build(BuildContext context) {
    final neg = net < 0;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: neg ? AppColors.dangerBg : const Color(0xFFE3F4EA),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Untung bersih',
              style: ui(15, weight: FontWeight.w800),
            ),
          ),
          Text(
            neg ? '- ${rp(-net)}' : rp(net),
            style: mono(
              22,
              weight: FontWeight.w600,
              color: neg ? AppColors.danger : AppColors.beli,
            ),
          ),
        ],
      ),
    );
  }
}

class _RefundRow extends StatelessWidget {
  const _RefundRow({
    required this.order,
    required this.onWa,
    required this.onDone,
  });
  final Order order;
  final VoidCallback onWa;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final o = order;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warnBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Refund ${o.customer}',
                  style: ui(
                    15,
                    weight: FontWeight.w800,
                    color: AppColors.kosongInk,
                  ),
                ),
              ),
              Text(
                rp(o.price + o.fee),
                style: mono(
                  14.5,
                  weight: FontWeight.w600,
                  color: AppColors.kosongInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${o.name} · ${o.status.label}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ui(13, color: AppColors.warnInk),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _Btn('Chat WA', onWa, AppColors.tag, AppColors.ink),
              ),
              const SizedBox(width: AppSpace.x4),
              Expanded(child: _Btn('Beres', onDone, AppColors.ink, _white)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  const _Btn(this.label, this.onTap, this.bg, this.fg);
  final String label;
  final VoidCallback onTap;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    child: Container(
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Text(
        label,
        style: ui(14, weight: FontWeight.w800, color: fg),
      ),
    ),
  );
}

class _BrandRow extends StatelessWidget {
  const _BrandRow(this.b, {required this.last});
  final BrandTotal b;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.brand,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ui(15, weight: FontWeight.w700),
                ),
                Text(
                  '${b.count} barang · belanja ${rk(b.spend)}',
                  style: AppText.meta,
                ),
              ],
            ),
          ),
          Text(
            rk(b.fee),
            style: mono(15, weight: FontWeight.w600, color: AppColors.beli),
          ),
        ],
      ),
    );
  }
}

class _EventFeeRow extends StatelessWidget {
  const _EventFeeRow({
    required this.name,
    required this.fee,
    required this.current,
    required this.last,
  });
  final String name;
  final int fee;
  final bool current;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ui(
                15,
                weight: current ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
          Text(
            rp(fee),
            style: mono(14.5, weight: FontWeight.w600, color: AppColors.beli),
          ),
        ],
      ),
    );
  }
}
