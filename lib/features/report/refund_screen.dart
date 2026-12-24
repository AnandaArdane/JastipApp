import 'package:material_ui/material_ui.dart';

import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/screen_header.dart';
import '../orders/format.dart';
import '../orders/order.dart';
import '../orders/widgets/status_badge.dart';
import 'report_screen.dart' show DashedLine;

const _onDark = Color(0xFFBDB5A8);
const _white = Color(0xFFFFFFFF);
const _onLight = Color(0xFFF5F1EA);
const _refundOnDark = Color(0xFFFFB38A);
const _doneOnDark = Color(0xFF7FE0AE);
const _doneBg = Color(0xFFE2F4EC);
const _doneInk = Color(0xFF0A6B46);

/// Refund per pelanggan (layar I1): berapa yang harus dikembalikan ke tiap
/// pelanggan, rinciannya, dan satu ketukan "Sudah transfer balik". Refund
/// selalu harga + fee.
class RefundScreen extends StatefulWidget {
  const RefundScreen({
    super.key,
    required this.repository,
    required this.event,
  });

  final JastipRepository repository;
  final JastipEvent event;

  @override
  State<RefundScreen> createState() => _RefundScreenState();
}

/// Refund satu pelanggan di satu bazaar.
class _Refund {
  _Refund(this.name, this.wa, this.orders);
  final String name;
  final String wa;
  final List<Order> orders;

  /// Barang kosong/batal yang sudah dibayar. Dasar hitungan refund.
  late final List<Order> items = [
    for (final o in orders)
      if ((o.status == OrderStatus.kosong || o.status == OrderStatus.batal) &&
          o.paid)
        o,
  ];
  late final List<Order> open = [
    for (final o in items)
      if (!o.refunded) o,
  ];
  late final List<Order> closed = [
    for (final o in items)
      if (o.refunded) o,
  ];

  static int _sum(Iterable<Order> l) =>
      l.fold(0, (s, o) => s + o.price + o.fee);

  int get total => _sum(open);
  int get closedTotal => _sum(closed);

  /// Semua uang yang sudah masuk dari pelanggan ini di bazaar ini.
  int get paidIn => _sum(orders.where((o) => o.paid));

  /// Dipakai belanja: barang Dibeli.
  late final List<Order> bought = [
    for (final o in orders)
      if (o.paid && o.status == OrderStatus.dibeli) o,
  ];
  int get used => _sum(bought);
}

class _RefundScreenState extends State<RefundScreen> {
  final _toast = ToastController();
  bool _doneOpen = false;

  JastipRepository get _repo => widget.repository;

  @override
  void dispose() {
    _toast.dispose();
    super.dispose();
  }

  List<_Refund> _byCustomer() {
    final m = <String, List<Order>>{};
    for (final o in _repo.ordersOf(widget.event.id)) {
      m
          .putIfAbsent(
            o.customerId.isEmpty ? o.customer : o.customerId,
            () => [],
          )
          .add(o);
    }
    final list = [
      for (final l in m.values) _Refund(l.first.customer, l.first.wa, l),
    ];
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Future<void> _done(_Refund r) async {
    final prev = r.open;
    for (final o in prev) {
      await _repo.saveOrder(o.copyWith(refunded: true));
    }
    _toast.show(
      'Refund ${r.name} beres. ${rp(r.total)} tercatat.',
      onUndo: () async {
        for (final o in prev) {
          await _repo.saveOrder(o);
        }
      },
    );
  }

  Future<void> _undo(_Refund r) async {
    final prev = r.closed;
    for (final o in prev) {
      await _repo.saveOrder(o.copyWith(refunded: false));
    }
    _toast.show('Refund ${r.name} dikembalikan ke daftar.');
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final all = _byCustomer();
        final pending = [
          for (final r in all)
            if (r.open.isNotEmpty) r,
        ];
        final done = [
          for (final r in all)
            if (r.open.isEmpty && r.closed.isNotEmpty) r,
        ];
        final total = pending.fold(0, (s, r) => s + r.total);
        final itemN = pending.fold(0, (s, r) => s + r.open.length);
        final doneTotal = done.fold(0, (s, r) => s + r.closedTotal);
        return Scaffold(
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
                    title: 'Refund',
                    subtitle:
                        '${widget.event.name} · ${widget.event.dateRange}',
                  ),
                  const SizedBox(height: 10),
                  _Hero(
                    total: total,
                    customers: pending.length,
                    items: itemN,
                    done: doneTotal,
                  ),
                  const SizedBox(height: 10),
                  for (final r in pending) ...[
                    _Card(refund: r, onDone: () => _done(r)),
                    const SizedBox(height: 10),
                  ],
                  if (pending.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: _doneBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Semua refund sudah beres',
                            style: ui(
                              16,
                              weight: FontWeight.w700,
                              color: _doneInk,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tidak ada uang pelanggan yang tertahan.',
                            style: ui(13, color: const Color(0xFF2F6B53)),
                          ),
                        ],
                      ),
                    ),
                  if (done.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _DoneSection(
                      done: done,
                      total: doneTotal,
                      open: _doneOpen,
                      onToggle: () => setState(() => _doneOpen = !_doneOpen),
                      onUndo: _undo,
                    ),
                  ],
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

class _Hero extends StatelessWidget {
  const _Hero({
    required this.total,
    required this.customers,
    required this.items,
    required this.done,
  });
  final int total;
  final int customers;
  final int items;
  final int done;

  Widget _stat(String value, String label, {Color color = _onLight}) =>
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: mono(16, weight: FontWeight.w600, color: color),
            ),
            const SizedBox(height: 1),
            Text(label, style: ui(11, color: _onDark)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
    decoration: BoxDecoration(
      color: AppColors.ink,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PERLU DIKEMBALIKAN',
          style: ui(
            11,
            weight: FontWeight.w800,
            color: _onDark,
            letterSpacingEm: .1,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          rp(total),
          style: mono(
            30,
            weight: FontWeight.w600,
            color: total == 0 ? _doneOnDark : _refundOnDark,
            letterSpacingEm: -.03,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          total == 0
              ? 'Tidak ada refund yang tertunda'
              : '$customers pelanggan · $items barang kosong atau batal',
          style: ui(12.5, color: _onDark),
        ),
        const SizedBox(height: 8),
        const DashedLine(color: Color(0xFF4A453E)),
        const SizedBox(height: 10),
        Row(
          children: [
            _stat('$customers', 'Pelanggan'),
            _stat('$items', 'Barang'),
            _stat(rkTotal(done), 'Sudah beres', color: _doneOnDark),
          ],
        ),
      ],
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.refund, required this.onDone});
  final _Refund refund;
  final VoidCallback onDone;

  Widget _sumRow(String l, String r, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 1),
    child: Row(
      children: [
        Expanded(
          child: Text(
            l,
            style: ui(
              12.5,
              weight: bold ? FontWeight.w800 : FontWeight.w400,
              color: bold ? AppColors.ink : AppColors.label,
            ),
          ),
        ),
        Text(
          r,
          style: mono(
            12.5,
            weight: bold ? FontWeight.w600 : FontWeight.w500,
            color: bold ? AppColors.ink : AppColors.label,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final r = refund;
    final alreadyBack = r.closedTotal;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.tag,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ui(
                          18,
                          weight: FontWeight.w800,
                          letterSpacingEm: -.02,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(r.wa, style: mono(12.5, color: AppColors.ink2)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Refund', style: ui(11, color: AppColors.ink2)),
                    Text(
                      rp(r.total),
                      style: mono(
                        19,
                        weight: FontWeight.w600,
                        color: AppColors.brand,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          for (final o in r.open)
            Container(
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.rowLine)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          o.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ui(15, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            o.brand,
                            if (o.variant.isNotEmpty) o.variant,
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ui(12.5, color: AppColors.ink2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        rk(o.price + o.fee),
                        style: mono(14.5, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${o.price ~/ 1000} + ${o.fee ~/ 1000}',
                        style: mono(11, color: AppColors.ink2),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  StatusBadge(o.status, width: 58, height: 22, fontSize: 10.5),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
            decoration: const BoxDecoration(
              color: AppColors.cardFoot,
              border: Border(top: BorderSide(color: AppColors.rowLine)),
            ),
            child: Column(
              children: [
                _sumRow('Transfer masuk', rkTotal(r.paidIn)),
                if (r.used > 0)
                  _sumRow(
                    'Dipakai belanja (${r.bought.length} barang)',
                    '- ${rkTotal(r.used)}',
                  ),
                if (alreadyBack > 0)
                  _sumRow('Sudah dikembalikan', '- ${rkTotal(alreadyBack)}'),
                _sumRow('Harus dikembalikan', rp(r.total), bold: true),
              ],
            ),
          ),
          Container(
            color: AppColors.cardFoot,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: PressScale(
              onTap: onDone,
              child: Container(
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.beli,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Sudah transfer balik',
                  style: ui(14, weight: FontWeight.w800, color: _white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoneSection extends StatelessWidget {
  const _DoneSection({
    required this.done,
    required this.total,
    required this.open,
    required this.onToggle,
    required this.onUndo,
  });
  final List<_Refund> done;
  final int total;
  final bool open;
  final VoidCallback onToggle;
  final void Function(_Refund) onUndo;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.tag,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PressScale(
          onTap: onToggle,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sudah beres',
                        style: ui(15, weight: FontWeight.w700),
                      ),
                      Text(
                        '${done.length} pelanggan · ${rp(total)} dikembalikan',
                        style: ui(12.5, color: AppColors.label),
                      ),
                    ],
                  ),
                ),
                Text(
                  open ? 'Tutup' : 'Lihat',
                  style: ui(12.5, weight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
        if (open)
          for (final r in done)
            Container(
              constraints: const BoxConstraints(minHeight: 60),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.rowLine)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ui(14.5, weight: FontWeight.w700),
                        ),
                        Text(
                          r.closed.map((o) => o.name).join(', '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ui(12.5, color: AppColors.ink2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    rkTotal(r.closedTotal),
                    style: mono(14, weight: FontWeight.w600, color: _doneInk),
                  ),
                  const SizedBox(width: 10),
                  PressScale(
                    onTap: () => onUndo(r),
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.tag,
                        border: Border.all(color: AppColors.line),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Urungkan',
                        style: ui(12.5, weight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    ),
  );
}
