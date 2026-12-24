import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/dashed_border.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/svg_icon.dart';
import '../orders/format.dart';
import '../orders/order.dart';
import 'accounts_screen.dart';
import 'payment_message.dart';

typedef Launcher = Future<bool> Function(Uri uri, {LaunchMode mode});

/// Barang milik satu pelanggan yang bisa ditagih sekaligus: belum dicek atau
/// Ada, belum transfer, dan harga serta fee sudah terisi.
List<Order> groupableFor(JastipRepository repo, Order order) {
  // Per customerId, sama seperti kartu pelanggan: dua orang bernama sama tidak
  // boleh tercampur dalam satu tagihan.
  return [
    for (final o in repo.ordersOf(order.eventId))
      if (o.billable && o.customerId == order.customerId) o,
  ];
}

Future<bool> _show(BuildContext context, Widget sheet) async {
  final ok = await Navigator.of(context).push<bool>(
    PageRouteBuilder<bool>(
      opaque: false,
      barrierDismissible: true,
      barrierLabel: 'Tutup',
      barrierColor: AppColors.scrim,
      transitionDuration: AppMotion.sheet,
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, _, _) => sheet,
      transitionsBuilder: (_, a, _, child) => SlideTransition(
        position: Tween(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: a, curve: AppMotion.sheetCurve)),
        child: child,
      ),
    ),
  );
  return ok ?? false;
}

/// Buka lembar Tagih. Hasil true kalau pesan dibuka di WhatsApp.
Future<bool> showBillSheet(
  BuildContext context, {
  required JastipRepository repository,
  required String orderId,
  required Launcher launcher,
}) => _show(
  context,
  BillSheet(repository: repository, orderId: orderId, launcher: launcher),
);

/// Buka lembar Refund. Hasil true kalau pesan terkirim dan refund dicatat.
Future<bool> showRefundSheet(
  BuildContext context, {
  required JastipRepository repository,
  required List<Order> orders,
  required Launcher launcher,
}) => _show(
  context,
  RefundSheet(repository: repository, orders: orders, launcher: launcher),
);

/// Lembar "Tagih [pelanggan]": pilih barang, gaya pesan, dan rekening, lalu
/// kirim total transfer lewat WA.
class BillSheet extends StatefulWidget {
  const BillSheet({
    super.key,
    required this.repository,
    required this.orderId,
    this.launcher = launchUrl,
    this.now = DateTime.now,
  });

  final JastipRepository repository;
  final String orderId;
  final Launcher launcher;
  final DateTime Function() now;

  @override
  State<BillSheet> createState() => _BillSheetState();
}

class _BillSheetState extends State<BillSheet> {
  final _toast = ToastController();
  late final Order _tapped = widget.repository.orderById(widget.orderId)!;
  late final Set<String> _chosen = {
    for (final o in groupableFor(_repo, _tapped)) o.id,
  };
  ReceiptStyle _style = ReceiptStyle.struk;
  String? _accountId;
  bool _sending = false;

  JastipRepository get _repo => widget.repository;

  @override
  void dispose() {
    _toast.dispose();
    super.dispose();
  }

  BankAccount? get _account {
    for (final a in _repo.accounts) {
      if (a.id == _accountId) return a;
    }
    return _repo.defaultAccount;
  }

  String? get _eventName {
    for (final e in _repo.events) {
      if (e.id == _tapped.eventId) return e.name;
    }
    return null;
  }

  String _message(List<Order> chosen) => buildReceiptMessage(
    orders: chosen,
    date: widget.now(),
    account: _account,
    style: _style,
    eventName: _eventName,
  );

  bool _none(List<Order> chosen) {
    if (chosen.isEmpty) _toast.show('Pilih minimal satu barang');
    return chosen.isEmpty;
  }

  Future<bool> _open(String number, List<Order> chosen) async {
    final ok = await widget.launcher(
      Uri.parse(
        'https://wa.me/$number?text=${Uri.encodeComponent(_message(chosen))}',
      ),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) _toast.show('WhatsApp tidak bisa dibuka');
    return ok;
  }

  /// Buka WhatsApp tanpa nomor, untuk melihat pesan dulu sebelum dikirim.
  Future<void> _peek(List<Order> chosen) async {
    if (!_none(chosen)) await _open('', chosen);
  }

  Future<void> _copy(List<Order> chosen) async {
    if (_none(chosen)) return;
    await Clipboard.setData(ClipboardData(text: _message(chosen)));
    if (mounted) _toast.show('Pesan disalin, siap ditempel di WhatsApp');
  }

  Future<void> _send(List<Order> chosen) async {
    if (_sending || _none(chosen)) return;
    final number = waNumber(_tapped.wa);
    if (number.isEmpty) {
      _toast.show('Nomor WA ${_tapped.customer} belum ada');
      return;
    }
    _sending = true;
    try {
      if (!await _open(number, chosen)) return;
      final at = widget.now();
      for (final o in chosen) {
        await _repo.saveOrder(o.copyWith(infoSentAt: at));
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      _sending = false;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _repo,
    builder: (context, _) {
      final candidates = groupableFor(_repo, _tapped);
      final chosen = [
        for (final o in candidates)
          if (_chosen.contains(o.id)) o,
      ];
      final total = chosen.fold<int>(0, (s, o) => s + o.price + o.fee);
      return _SheetFrame(
        toast: _toast,
        title: 'Tagih ${_tapped.customer}',
        subtitle: 'Semua barang yang belum dibayar sudah tercentang. Hilangkan centang untuk melewatkan.',
        children: [
          _Rows([
            for (final o in candidates)
              _Row(
                order: o,
                on: _chosen.contains(o.id),
                onTap: () => setState(() {
                  if (!_chosen.add(o.id)) _chosen.remove(o.id);
                }),
              ),
          ]),
          _Total('Total yang ditransfer (${chosen.length} barang)', total),
          const _Label('Gaya pesan WhatsApp'),
          Row(
            children: [
              for (final st in ReceiptStyle.values) ...[
                if (st != ReceiptStyle.values.first)
                  const SizedBox(width: AppSpace.x3),
                Expanded(
                  child: PressScale(
                    onTap: () => setState(() => _style = st),
                    child: Container(
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _style == st ? AppColors.ink : AppColors.tag,
                        border: _style == st
                            ? null
                            : Border.all(color: AppColors.line),
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                      ),
                      child: Text(
                        st.label,
                        style: ui(
                          13,
                          weight: FontWeight.w700,
                          color: _style == st
                              ? const Color(0xFFFFFFFF)
                              : AppColors.label,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const _Label('Transfer ke rekening'),
          if (_repo.accounts.isEmpty)
            PressScale(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AccountsScreen(repository: _repo),
                ),
              ),
              child: DashedBorder(
                child: SizedBox(
                  height: 52,
                  child: Center(
                    child: Text(
                      'Tambah rekening dulu',
                      style: ui(13.5, weight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                children: [
                  for (final a in _repo.accounts) ...[
                    if (a != _repo.accounts.first)
                      const SizedBox(width: AppSpace.x3),
                    _AccountTile(
                      a,
                      on: a.id == _account?.id,
                      onTap: () => setState(() => _accountId = a.id),
                    ),
                  ],
                ],
              ),
            ),
          PressScale(
            onTap: () => _peek(chosen),
            child: Container(
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.waBg,
                borderRadius: BorderRadius.circular(AppRadius.input),
              ),
              child: Text(
                'Cek di WA',
                style: ui(
                  13.5,
                  weight: FontWeight.w800,
                  color: AppColors.waInk,
                ),
              ),
            ),
          ),
          PressScale(
            onTap: () => _copy(chosen),
            semanticLabel: 'Salin pesan',
            child: _Bubble(
              chosen.isEmpty ? 'Pilih minimal satu barang.' : _message(chosen),
            ),
          ),
          _Buttons(
            label: chosen.isEmpty ? 'Pilih barang dulu' : 'Kirim WA',
            onSend: () => _send(chosen),
          ),
        ],
      );
    },
  );
}

/// Lembar "Refund [pelanggan]": rincian uang yang dikembalikan dan pesannya.
class RefundSheet extends StatefulWidget {
  const RefundSheet({
    super.key,
    required this.repository,
    required this.orders,
    this.launcher = launchUrl,
  });

  final JastipRepository repository;

  /// Barang satu pelanggan yang perlu direfund. Tidak boleh kosong.
  final List<Order> orders;
  final Launcher launcher;

  @override
  State<RefundSheet> createState() => _RefundSheetState();
}

class _RefundSheetState extends State<RefundSheet> {
  final _toast = ToastController();
  bool _sending = false;

  @override
  void dispose() {
    _toast.dispose();
    super.dispose();
  }

  String get _message => buildRefundMessage(
    customer: widget.orders.first.customer,
    orders: widget.orders,
  );

  Future<void> _send() async {
    if (_sending) return;
    final c = widget.orders.first;
    final number = waNumber(c.wa);
    if (number.isEmpty) {
      _toast.show('Nomor WA ${c.customer} belum ada');
      return;
    }
    _sending = true;
    try {
      final ok = await widget.launcher(
        Uri.parse(
          'https://wa.me/$number?text=${Uri.encodeComponent(_message)}',
        ),
        mode: LaunchMode.externalApplication,
      );
      if (!ok) {
        if (mounted) _toast.show('WhatsApp tidak bisa dibuka');
        return;
      }
      for (final o in widget.orders) {
        await widget.repository.saveOrder(o.copyWith(refunded: true));
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      _sending = false;
    }
  }

  @override
  Widget build(BuildContext context) => _SheetFrame(
    toast: _toast,
    title: 'Refund ${widget.orders.first.customer}',
    subtitle: 'Uang yang sudah ditransfer dikembalikan penuh: harga + fee.',
    children: [
      _Rows([for (final o in widget.orders) _Row(order: o)]),
      _Total(
        'Total refund',
        widget.orders.fold<int>(0, (s, o) => s + o.price + o.fee),
      ),
      _Bubble(_message),
      _Buttons(label: 'Kirim, tandai sudah direfund', onSend: _send),
    ],
  );
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({
    required this.toast,
    required this.title,
    required this.subtitle,
    required this.children,
  });
  final ToastController toast;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final bottom = mq.padding.bottom;
    final room = mq.size.height - mq.padding.top - 24;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              constraints: BoxConstraints(maxHeight: room < 678 ? room : 678),
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.sheet),
                ),
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  10,
                  20,
                  28 + (bottom > 0 ? bottom - 12 : 0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppColors.grab,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    Text(title, style: AppText.sheetTitle),
                    Text(subtitle, style: ui(13, color: AppColors.label)),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
          AppToast(controller: toast),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: ui(
      12,
      weight: FontWeight.w800,
      color: AppColors.ink2,
      letterSpacingEm: .08,
    ),
  );
}

class _Rows extends StatelessWidget {
  const _Rows(this.rows);
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.tag,
      borderRadius: BorderRadius.circular(AppRadius.box),
    ),
    padding: const EdgeInsets.all(1),
    foregroundDecoration: BoxDecoration(
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(AppRadius.box),
    ),
    child: Column(
      children: [
        for (final row in rows)
          DecoratedBox(
            position: DecorationPosition.foreground,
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
  const _Row({required this.order, this.on, this.onTap});
  final Order order;

  /// Null: tanpa kotak centang (lembar refund).
  final bool? on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        children: [
          if (on != null) ...[
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on! ? AppColors.beli : AppColors.tag,
                border: Border.all(
                  color: on! ? AppColors.beli : AppColors.grab,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(7),
              ),
              child: on!
                  ? const SvgIcon(
                      Icons24.check,
                      size: 13,
                      color: Color(0xFFFFFFFF),
                      strokeWidth: 3,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(order.name, style: ui(14, weight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Text(
            rkTotal(order.price + order.fee),
            style: mono(13.5, weight: FontWeight.w600),
          ),
        ],
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      checked: on,
      child: PressScale(onTap: onTap, child: row),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.label, this.amount);
  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) => DashedBorder(
    radius: AppRadius.box,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: ui(14, weight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Text(rp(amount), style: mono(17, weight: FontWeight.w600)),
        ],
      ),
    ),
  );
}

class _AccountTile extends StatelessWidget {
  const _AccountTile(this.a, {required this.on, required this.onTap});
  final BankAccount a;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minWidth: 116, minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.tag,
        border: Border.all(
          color: on ? AppColors.ink : AppColors.line,
          width: on ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(a.bank, style: ui(13.5, weight: FontWeight.w700)),
          const SizedBox(height: 1),
          Text(a.number, style: mono(10.5, color: AppColors.ink2)),
        ],
      ),
    ),
  );
}

/// Pratinjau pesan WA. Bagian struk (di antara tiga backtick) tampil di kotak
/// putih berhuruf mono, seperti di WhatsApp.
class _Bubble extends StatelessWidget {
  const _Bubble(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    const mark = '```';
    final end = message.lastIndexOf(mark);
    final struk = message.startsWith(mark) && end > 0;
    final rest = struk ? message.substring(end + 3).trim() : message;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.waBg,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(14),
          topRight: Radius.circular(14),
          bottomRight: Radius.circular(14),
          bottomLeft: Radius.circular(4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          if (struk)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.tag,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  message.substring(3, end),
                  softWrap: false,
                  style: mono(11.5, height: 1.45),
                ),
              ),
            ),
          if (rest.isNotEmpty) Text(rest, style: ui(13, height: 1.5)),
        ],
      ),
    );
  }
}

class _Buttons extends StatelessWidget {
  const _Buttons({required this.label, required this.onSend});
  final String label;
  final VoidCallback onSend;

  Widget _btn(String text, VoidCallback onTap, {required bool primary}) =>
      PressScale(
        onTap: onTap,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: primary ? AppColors.beli : AppColors.tag,
            border: primary ? null : Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(AppRadius.box),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              style: ui(
                15,
                weight: FontWeight.w800,
                color: primary ? const Color(0xFFFFFFFF) : AppColors.ink,
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _btn(
          'Batal',
          () => Navigator.of(context).maybePop(),
          primary: false,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(flex: 2, child: _btn(label, onSend, primary: true)),
    ],
  );
}
