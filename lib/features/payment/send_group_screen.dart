import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/svg_icon.dart';
import '../orders/format.dart';
import '../orders/order.dart';
import 'accounts_screen.dart';
import 'payment_message.dart';
import 'send_info_screen.dart';

/// Barang milik satu pelanggan yang bisa ditagih sekaligus: belum dicek atau
/// Ada, belum transfer, dan harga serta fee sudah terisi.
List<Order> groupableFor(JastipRepository repo, Order order) {
  final key = order.customer.trim().toLowerCase();
  return [
    for (final o in repo.ordersOf(order.eventId))
      if (o.billable && o.customer.trim().toLowerCase() == key) o,
  ];
}

/// Kirim satu pesan WA untuk beberapa barang (papan C4). Pelanggan otomatis
/// dari barang yang diketuk; layar ini tidak memilih pelanggan.
class SendGroupScreen extends StatefulWidget {
  const SendGroupScreen({
    super.key,
    required this.repository,
    required this.orderId,
    this.launcher = launchUrl,
    this.now = DateTime.now,
  });

  final JastipRepository repository;
  final String orderId;
  final Future<bool> Function(Uri uri, {LaunchMode mode}) launcher;
  final DateTime Function() now;

  @override
  State<SendGroupScreen> createState() => _SendGroupScreenState();
}

class _SendGroupScreenState extends State<SendGroupScreen> {
  final _toast = ToastController();
  late final Set<String> _chosen = {
    for (final o in groupableFor(widget.repository, _tapped0)) o.id,
  };
  ReceiptStyle _style = ReceiptStyle.struk;
  String? _accountId;
  bool _sent = false;

  JastipRepository get _repo => widget.repository;
  Order get _tapped => _repo.orderById(widget.orderId)!;
  Order get _tapped0 => widget.repository.orderById(widget.orderId)!;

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

  List<Order> _selected(List<Order> candidates) => [
    for (final o in candidates)
      if (_chosen.contains(o.id)) o,
  ];

  String _message(List<Order> chosen) => buildReceiptMessage(
    orders: chosen,
    date: widget.now(),
    account: _account,
    style: _style,
  );

  /// Buka WhatsApp tanpa nomor, untuk melihat pesan dulu sebelum dikirim.
  Future<void> _peek(List<Order> chosen) async {
    if (chosen.isEmpty) {
      _toast.show('Pilih minimal satu barang dulu');
      return;
    }
    final ok = await widget.launcher(
      Uri.parse('https://wa.me/?text=${Uri.encodeComponent(_message(chosen))}'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) _toast.show('WhatsApp tidak bisa dibuka');
  }

  Future<void> _copy(List<Order> chosen) async {
    if (chosen.isEmpty) {
      _toast.show('Pilih minimal satu barang dulu');
      return;
    }
    await Clipboard.setData(ClipboardData(text: _message(chosen)));
    _toast.show('Pesan disalin, siap ditempel di WhatsApp');
  }

  Future<void> _send(List<Order> chosen) async {
    if (chosen.isEmpty) {
      _toast.show('Pilih minimal satu barang dulu');
      return;
    }
    final number = waNumber(_tapped.wa);
    if (number.isEmpty) {
      _toast.show('Nomor WA ${_tapped.customer} belum ada');
      return;
    }
    final ok = await widget.launcher(
      Uri.parse(
        'https://wa.me/$number?text=${Uri.encodeComponent(_message(chosen))}',
      ),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) {
      _toast.show('WhatsApp tidak bisa dibuka');
      return;
    }
    final at = widget.now();
    for (final o in chosen) {
      await _repo.saveOrder(o.copyWith(infoSentAt: at));
    }
    if (!mounted) return;
    setState(() => _sent = true);
    _toast.show(
      'Tagihan ${rp(chosen.fold<int>(0, (s, o) => s + o.price + o.fee))} '
      'dikirim ke ${_tapped.customer.split(' ').first}. Status: menunggu transfer',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final t = _tapped;
        final candidates = groupableFor(_repo, t);
        final chosen = _selected(candidates);
        final total = chosen.fold<int>(0, (s, o) => s + o.price + o.fee);
        final top = MediaQuery.paddingOf(context).top;
        final bottom = MediaQuery.paddingOf(context).bottom;
        final initials = t.customer
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((w) => w.isEmpty ? '' : w[0].toUpperCase())
            .join();
        return Scaffold(
          body: Stack(
            children: [
              ListView(
                padding: EdgeInsets.fromLTRB(16, top + 6, 16, 150 + bottom),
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
                              'Tagih pelanggan',
                              style: ui(
                                20,
                                weight: FontWeight.w800,
                                letterSpacingEm: -.02,
                              ),
                            ),
                            Text(
                              'Pilih barang, kirim total transfer lewat WA',
                              style: AppText.bodySecondary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.tag,
                      border: Border.all(color: AppColors.line),
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.ink,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            initials,
                            style: ui(
                              14,
                              weight: FontWeight.w800,
                              color: const Color(0xFFFFFFFF),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.customer,
                                style: ui(16, weight: FontWeight.w800),
                              ),
                              Text(
                                formatPhone(t.wa),
                                style: mono(12.5, color: AppColors.ink2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SectionLabel('Barang yang disertakan'),
                  for (final o in candidates) ...[
                    PressScale(
                      onTap: () => setState(() {
                        if (!_chosen.add(o.id)) _chosen.remove(o.id);
                      }),
                      child: _ItemRow(order: o, on: _chosen.contains(o.id)),
                    ),
                    const SizedBox(height: AppSpace.x3),
                  ],
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.ink, width: 1.5),
                      borderRadius: BorderRadius.circular(AppRadius.input),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Total yang ditransfer (${chosen.length} barang)',
                            style: ui(13.5, weight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          rp(total),
                          style: mono(19, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Barang yang sudah transfer tidak muncul di sini. Harga dan fee diubah di detail titipan.',
                    style: ui(12, color: AppColors.ink2),
                  ),
                  Row(
                    children: [
                      const Expanded(child: SectionLabel('Transfer ke')),
                      PressScale(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AccountsScreen(repository: _repo),
                          ),
                        ),
                        child: SizedBox(
                          height: 44,
                          child: Center(
                            child: Text(
                              'Atur rekening',
                              style: ui(12.5, weight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_repo.accounts.isEmpty)
                    Text(
                      'Belum ada rekening. Ketuk "Atur rekening" untuk menambah.',
                      style: AppText.bodySecondary,
                    )
                  else
                    SizedBox(
                      height: 66,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _repo.accounts.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: AppSpace.x3),
                        itemBuilder: (_, i) {
                          final a = _repo.accounts[i];
                          return PressScale(
                            onTap: () => setState(() => _accountId = a.id),
                            child: SizedBox(
                              width: 250,
                              child: AccountPick(a, on: a.id == _account?.id),
                            ),
                          );
                        },
                      ),
                    ),
                  const SectionLabel('Gaya pesan'),
                  Row(
                    children: [
                      for (final st in ReceiptStyle.values) ...[
                        Expanded(
                          child: PressScale(
                            onTap: () => setState(() => _style = st),
                            child: Container(
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _style == st
                                    ? AppColors.ink
                                    : AppColors.tag,
                                border: Border.all(color: AppColors.line),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.button,
                                ),
                              ),
                              child: Text(
                                st.label,
                                style: ui(
                                  14,
                                  weight: FontWeight.w800,
                                  color: _style == st
                                      ? const Color(0xFFFFFFFF)
                                      : AppColors.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (st != ReceiptStyle.values.last)
                          const SizedBox(width: AppSpace.x3),
                      ],
                    ],
                  ),
                  Row(
                    children: [
                      const Expanded(child: SectionLabel('Pesan WhatsApp')),
                      PressScale(
                        onTap: () => _copy(chosen),
                        child: SizedBox(
                          height: 44,
                          child: Center(
                            child: Text(
                              'Salin pesan',
                              style: ui(
                                12.5,
                                weight: FontWeight.w800,
                              ).copyWith(decoration: TextDecoration.underline),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F5E1),
                      border: Border.all(color: const Color(0xFFCFE6C6)),
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: Text(
                      chosen.isEmpty
                          ? 'Pilih minimal satu barang.'
                          : _message(chosen),
                      style: _style == ReceiptStyle.struk && chosen.isNotEmpty
                          ? mono(11.5, height: 1.4)
                          : ui(13.5, height: 1.55),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    bottom > 0 ? bottom + 4 : 28,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: _sent
                      ? Row(
                          children: [
                            Expanded(
                              flex: 10,
                              child: BottomButton(
                                'Kirim ulang',
                                onTap: () => _send(chosen),
                                bg: AppColors.tag,
                                fg: AppColors.ink,
                                border: true,
                              ),
                            ),
                            const SizedBox(width: AppSpace.x4),
                            Expanded(
                              flex: 14,
                              child: BottomButton(
                                'Kembali belanja',
                                onTap: () => Navigator.of(context).maybePop(),
                                bg: AppColors.ink,
                                fg: const Color(0xFFFFFFFF),
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                              flex: 10,
                              child: BottomButton(
                                'Cek di WA',
                                onTap: () => _peek(chosen),
                                bg: AppColors.tag,
                                fg: AppColors.ink,
                                border: true,
                              ),
                            ),
                            const SizedBox(width: AppSpace.x4),
                            Expanded(
                              flex: 14,
                              child: BottomButton(
                                chosen.isEmpty
                                    ? 'Pilih barang dulu'
                                    : 'Kirim WA',
                                onTap: () => _send(chosen),
                                bg: chosen.isEmpty
                                    ? AppColors.grab
                                    : AppColors.beli,
                                fg: chosen.isEmpty
                                    ? AppColors.ink2
                                    : const Color(0xFFFFFFFF),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              AppToast(controller: _toast),
            ],
          ),
        );
      },
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.order, required this.on});
  final Order order;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final meta = [
      o.brand,
      o.variant,
      o.size,
    ].where((s) => s.trim().isNotEmpty).join(', ');
    return Opacity(
      opacity: on ? 1 : .6,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.tag,
          border: Border.all(
            color: on ? AppColors.ink : AppColors.line,
            width: on ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? AppColors.ink : AppColors.tag,
                border: on ? null : Border.all(color: AppColors.grab, width: 2),
                borderRadius: BorderRadius.circular(7),
              ),
              child: on
                  ? const SvgIcon(
                      Icons24.check,
                      size: 15,
                      color: Color(0xFFFFFFFF),
                      strokeWidth: 3,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(o.name, style: ui(14.5, weight: FontWeight.w800)),
                  Text(meta, style: ui(12, color: AppColors.ink2)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  rp(o.price + o.fee),
                  style: mono(13.5, weight: FontWeight.w600),
                ),
                Text(
                  '${rk(o.price)} + ${rk(o.fee)}',
                  style: mono(11, color: AppColors.ink2),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
