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
import '../../widgets/screen_header.dart';
import '../orders/format.dart';
import '../orders/order.dart';
import '../payment/payment_message.dart';
import '../shop/shop_nav.dart';
import 'report_data.dart';
import 'today_data.dart';
import 'widgets/cost_sheet.dart';
import 'widgets/today_view.dart';

const _onDark = AppColors.onMainDim;
const _white = Color(0xFFFFFFFF);
const _onLight = Color(0xFFF5F1EA);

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
  bool _todoOpen = false;
  bool _today = true;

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
    final text = buildRefundMessage(customer: o.customer, orders: [o]);
    final ok = await widget.launcher(
      Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(text)}'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) _toast.show('WhatsApp tidak bisa dibuka');
  }

  void _go(MainTab to) => switchTab(
    context,
    from: MainTab.report,
    to: to,
    repository: _repo,
    event: widget.event,
    contacts: widget.contacts,
    launcher: widget.launcher,
  );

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
        final brands = r.brandRows;
        final shown = _allBrands ? brands : brands.take(3).toList();
        final maxSpend = brands.fold(0, (m, b) => b.spend > m ? b.spend : m);
        final events = _repo.events;
        final fees = [for (final e in events) eventFee(_repo.ordersOf(e.id))];
        final maxFee = fees.fold(0, (m, f) => f > m ? f : m);
        final searching = _repo
            .ordersOf(widget.event.id)
            .where(
              (o) =>
                  o.status == OrderStatus.baru ||
                  o.status == OrderStatus.tersedia,
            )
            .length;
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
                    ScreenHeader(
                      title: 'Laporan',
                      subtitle:
                          '${widget.event.name} · ${widget.event.dateRange}',
                    ),
                    const SizedBox(height: 10),
                    _ViewSwitch(
                      today: _today,
                      onChange: (v) => setState(() => _today = v),
                    ),
                    const SizedBox(height: 12),
                    if (_today)
                      TodayView(
                        report: TodayReport(_repo.ordersOf(widget.event.id)),
                        onShop: () => _go(MainTab.shop),
                        onOrders: () => _go(MainTab.orders),
                      )
                    else ...[
                      _HeroCard(
                        report: r,
                        searching: searching,
                        onCost: () => setState(() => _costOpen = true),
                      ),
                      const SizedBox(height: 8),
                      _TodoBanner(
                        refunds: r.refunds,
                        open: _todoOpen,
                        onToggle: () => setState(() => _todoOpen = !_todoOpen),
                        onWa: _refundWa,
                        onDone: _done,
                      ),
                      _TitleRow(
                        'Rekap per brand',
                        action: brands.length > 3
                            ? (_allBrands
                                  ? 'Ringkas'
                                  : 'Lihat ${brands.length} brand')
                            : null,
                        onAction: () =>
                            setState(() => _allBrands = !_allBrands),
                      ),
                      const SizedBox(height: 8),
                      if (brands.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            'Belum ada barang yang dibeli.',
                            style: AppText.bodySecondary,
                          ),
                        )
                      else
                        Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: _cardDeco,
                          foregroundDecoration: _cardLine,
                          padding: const EdgeInsets.all(1),
                          child: Column(
                            children: [
                              const _TableHead(),
                              for (final b in shown)
                                _TableRow(
                                  name: b.brand,
                                  sub: b.sub,
                                  spend: b.spend == 0 ? '-' : rkTotal(b.spend),
                                  fee: b.fee == 0 ? '-' : rkTotal(b.fee),
                                  pct: maxSpend == 0 ? 0 : b.spend / maxSpend,
                                  bar: AppColors.main,
                                ),
                              _TableFoot(
                                spend: rkTotal(r.spend),
                                fee: rkTotal(r.fee),
                              ),
                            ],
                          ),
                        ),
                      const _TitleRow('Fee per event', note: 'semua bazaar'),
                      const SizedBox(height: 8),
                      Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: _cardDeco,
                        foregroundDecoration: _cardLine,
                        padding: const EdgeInsets.all(1),
                        child: Column(
                          children: [
                            for (var i = 0; i < events.length; i++)
                              _TableRow(
                                name: events[i].name,
                                sub: events[i].dateRange,
                                spend: rkTotal(
                                  eventSpend(_repo.ordersOf(events[i].id)),
                                ),
                                fee: rkTotal(fees[i]),
                                pct: maxFee == 0 ? 0 : fees[i] / maxFee,
                                bar: AppColors.beli,
                                bg: events[i].id == widget.event.id
                                    ? const Color(0xFFF2F6FF)
                                    : null,
                              ),
                          ],
                        ),
                      ),
                    ],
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
  borderRadius: BorderRadius.circular(AppRadius.card),
);

// Garis tepi digambar di atas isi, supaya sudutnya tidak tertutup baris.
final _cardLine = BoxDecoration(
  border: Border.all(color: AppColors.line),
  borderRadius: BorderRadius.circular(AppRadius.card),
);

class _TitleRow extends StatelessWidget {
  const _TitleRow(this.text, {this.action, this.onAction, this.note});
  final String text;
  final String? action;
  final VoidCallback? onAction;
  final String? note;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          text.toUpperCase(),
          style: ui(
            11.5,
            weight: FontWeight.w800,
            color: AppColors.ink2,
            letterSpacingEm: .1,
          ),
        ),
        if (action != null)
          PressScale(
            onTap: onAction,
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              child: Text(
                action!,
                style: ui(
                  12.5,
                  weight: FontWeight.w800,
                ).copyWith(decoration: TextDecoration.underline),
              ),
            ),
          )
        else if (note != null)
          Text(note!, style: ui(12, color: AppColors.ink2)),
      ],
    ),
  );
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.report,
    required this.searching,
    required this.onCost,
  });
  final EventReport report;
  final int searching;
  final VoidCallback onCost;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final neg = r.net < 0;
    String money(int n) => n < 0 ? '-${rkTotal(-n)}' : rkTotal(n);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        color: AppColors.main,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FEE JASTIP',
            style: ui(
              11,
              weight: FontWeight.w800,
              color: _onDark,
              letterSpacingEm: .1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            rp(r.fee),
            style: mono(
              30,
              weight: FontWeight.w600,
              color: const Color(0xFF7FE0AE),
              letterSpacingEm: -.03,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'dari ${r.bought.length} barang dibeli · $searching masih dicari',
            style: ui(12.5, color: _onDark),
          ),
          const SizedBox(height: 11),
          const DashedLine(color: Color(0xFF4A453E)),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _Stat(rkTotal(r.spend), 'Total belanja')),
              const SizedBox(width: 8),
              Expanded(
                child: PressScale(
                  onTap: onCost,
                  semanticLabel: 'Biaya event',
                  child: _Stat(
                    r.costTotal == 0 ? 'Tambah' : rkTotal(r.costTotal),
                    'Biaya event ›',
                    underline: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Stat(
                  money(r.net),
                  'Untung bersih',
                  color: neg
                      ? const Color(0xFFFF9B80)
                      : const Color(0xFF7FE0AE),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, {this.color, this.underline = false});
  final String value;
  final String label;
  final Color? color;
  final bool underline;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        maxLines: 1,
        style: mono(16, weight: FontWeight.w600, color: color ?? _onLight)
            .copyWith(
              decoration: underline ? TextDecoration.underline : null,
              decorationColor: const Color(0xFF6B655C),
            ),
      ),
      const SizedBox(height: 1),
      Text(label, style: ui(11, color: _onDark)),
    ],
  );
}

/// Garis putus-putus 1px (tepi atas kotak statistik di kartu gelap).
class DashedLine extends StatelessWidget {
  const DashedLine({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 1,
    width: double.infinity,
    child: CustomPaint(painter: _DashPainter(color)),
  );
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, .5), Offset(x + 3, .5), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Banner kuning "N perlu diberesin": ketuk untuk membuka daftar refund.
class _TodoBanner extends StatelessWidget {
  const _TodoBanner({
    required this.refunds,
    required this.open,
    required this.onToggle,
    required this.onWa,
    required this.onDone,
  });
  final List<Order> refunds;
  final bool open;
  final VoidCallback onToggle;
  final void Function(Order) onWa;
  final void Function(Order) onDone;

  @override
  Widget build(BuildContext context) {
    final n = refunds.length;
    final show = open && n > 0;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.warnBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          PressScale(
            onTap: n == 0 ? null : onToggle,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      n == 0
                          ? 'Semua beres, tidak ada refund'
                          : '$n perlu diberesin: refund',
                      style: ui(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppColors.kosongInk,
                      ),
                    ),
                  ),
                  if (n > 0)
                    Text(
                      show ? 'Tutup' : 'Lihat',
                      style: ui(
                        12.5,
                        weight: FontWeight.w800,
                        color: AppColors.kosongInk,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (show)
            for (final o in refunds)
              Container(
                constraints: const BoxConstraints(minHeight: 57),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFF0E3B5))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Refund ke ${o.customer}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ui(
                              13.5,
                              weight: FontWeight.w700,
                              color: AppColors.kosongInk,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '${o.name} ${o.status.label.toLowerCase()} · ${rk(o.price + o.fee)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ui(12, color: const Color(0xFF6B5200)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _MiniBtn('WA', () => onWa(o), AppColors.beli),
                    const SizedBox(width: 10),
                    _MiniBtn('Beres', () => onDone(o), AppColors.main),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _MiniBtn extends StatelessWidget {
  const _MiniBtn(this.label, this.onTap, this.bg);
  final String label;
  final VoidCallback onTap;
  final Color bg;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    child: Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        label,
        style: ui(12, weight: FontWeight.w800, color: _white),
      ),
    ),
  );
}

const _colBelanja = 64.0;
const _colFee = 52.0;

class _TableHead extends StatelessWidget {
  const _TableHead();

  @override
  Widget build(BuildContext context) {
    final st = ui(
      10.5,
      weight: FontWeight.w800,
      color: AppColors.ink2,
      letterSpacingEm: .08,
    );
    return Container(
      color: const Color(0xFFFAF8F4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text('BRAND', style: st)),
          const SizedBox(width: 10),
          SizedBox(
            width: _colBelanja,
            child: Text('BELANJA', textAlign: TextAlign.right, style: st),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: _colFee,
            child: Text('FEE', textAlign: TextAlign.right, style: st),
          ),
        ],
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.name,
    required this.sub,
    required this.spend,
    required this.fee,
    required this.pct,
    required this.bar,
    this.bg,
  });
  final String name;
  final String sub;
  final String spend;
  final String fee;
  final double pct;
  final Color bar;
  final Color? bg;

  @override
  Widget build(BuildContext context) {
    final num = mono(13.5, weight: FontWeight.w600);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        border: const Border(top: BorderSide(color: AppColors.rowLine)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ui(14, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 1),
                    Text(sub, style: ui(11.5, color: AppColors.ink2)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: _colBelanja,
                child: Text(spend, textAlign: TextAlign.right, style: num),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: _colFee,
                child: Text(
                  fee,
                  textAlign: TextAlign.right,
                  style: num.copyWith(color: AppColors.beli),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: Container(
              height: 4,
              color: AppColors.rowLine,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: pct.clamp(0.0, 1.0),
                child: Container(color: bar),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableFoot extends StatelessWidget {
  const _TableFoot({required this.spend, required this.fee});
  final String spend;
  final String fee;

  @override
  Widget build(BuildContext context) {
    final num = mono(14, weight: FontWeight.w600);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFFAF8F4),
        border: Border(top: BorderSide(color: AppColors.rowLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text('Total', style: ui(14, weight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: _colBelanja,
            child: Text(spend, textAlign: TextAlign.right, style: num),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: _colFee,
            child: Text(
              fee,
              textAlign: TextAlign.right,
              style: num.copyWith(color: AppColors.beli),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pilihan Hari ini | Hasil di bawah judul Laporan.
class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({required this.today, required this.onChange});
  final bool today;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: AppColors.segment,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        for (final (v, label) in const [(true, 'Hari ini'), (false, 'Hasil')])
          Expanded(
            child: Semantics(
              selected: v == today,
              child: PressScale(
                onTap: () => onChange(v),
                child: Container(
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: v == today ? AppColors.main : null,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    label,
                    style: ui(
                      13,
                      weight: FontWeight.w600,
                      color: v == today ? _white : AppColors.ink2,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
