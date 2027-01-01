import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/dashed_border.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/svg_icon.dart';
import '../orders/format.dart';
import '../orders/order.dart';
import '../orders/widgets/price_sheet.dart';
import 'accounts_screen.dart';
import 'payment_message.dart';

/// Kirim info harga dan cara transfer lewat WhatsApp (papan C1).
class SendInfoScreen extends StatefulWidget {
  const SendInfoScreen({
    super.key,
    required this.repository,
    required this.orderId,
    this.launcher = launchUrl,
    this.now = DateTime.now,
    this.onSeeWaiting,
  });

  final JastipRepository repository;
  final String orderId;
  final Future<bool> Function(Uri uri, {LaunchMode mode}) launcher;
  final DateTime Function() now;

  /// Dipanggil saat "Lihat menunggu transfer" diketuk (setelah terkirim).
  final VoidCallback? onSeeWaiting;

  @override
  State<SendInfoScreen> createState() => _SendInfoScreenState();
}

class _SendInfoScreenState extends State<SendInfoScreen> {
  final _toast = ToastController();
  late final TextEditingController _price;
  late final TextEditingController _fee;
  String? _accountId;
  bool _tried = false;
  bool _sent = false;

  JastipRepository get _repo => widget.repository;
  Order get _order => _repo.orderById(widget.orderId)!;

  @override
  void initState() {
    super.initState();
    final o = _order;
    _price = TextEditingController(
      text: o.price > 0 ? groupThousands(o.price) : '',
    );
    _fee = TextEditingController(text: o.fee > 0 ? groupThousands(o.fee) : '');
    _sent = o.infoSentAt != null;
  }

  @override
  void dispose() {
    _toast.dispose();
    _price.dispose();
    _fee.dispose();
    super.dispose();
  }

  BankAccount? get _account {
    for (final a in _repo.accounts) {
      if (a.id == _accountId) return a;
    }
    return _repo.defaultAccount;
  }

  String get _message => buildPaymentMessage(
    order: _order,
    price: parseMoney(_price.text),
    fee: parseMoney(_fee.text),
    account: _account,
    note: _repo.paymentNote,
  );

  bool _valid() {
    final p = parseMoney(_price.text), f = parseMoney(_fee.text);
    if (p > 0 && f > 0) return true;
    setState(() => _tried = true);
    _toast.show(p > 0 ? 'Isi fee jastip dulu' : 'Isi harga barang dulu');
    return false;
  }

  Future<void> _copy() async {
    if (!_valid()) return;
    await Clipboard.setData(ClipboardData(text: _message));
    _toast.show('Pesan disalin, siap ditempel di WhatsApp');
  }

  Future<void> _send() async {
    if (!_valid()) return;
    final o = _order;
    final number = waNumber(o.wa);
    if (number.isEmpty) {
      _toast.show('Nomor WA ${o.customer} belum ada');
      return;
    }
    final ok = await widget.launcher(
      Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(_message)}'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok) {
      _toast.show('WhatsApp tidak bisa dibuka');
      return;
    }
    await _repo.saveOrder(
      o.copyWith(
        price: parseMoney(_price.text),
        fee: parseMoney(_fee.text),
        infoSentAt: widget.now(),
      ),
    );
    if (!mounted) return;
    setState(() => _sent = true);
    _toast.show('Status: menunggu transfer dari ${o.customer}');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final o = _order;
        final p = parseMoney(_price.text), f = parseMoney(_fee.text);
        final top = MediaQuery.paddingOf(context).top;
        final bottom = MediaQuery.paddingOf(context).bottom;
        final info = [if (o.variant.isNotEmpty) o.variant, o.size].join(' · ');
        return Scaffold(
          body: Stack(
            children: [
              ListView(
                padding: EdgeInsets.fromLTRB(16, top + 10, 16, 150 + bottom),
                children: [
                  const ScreenHeader(
                    title: 'Barang ada',
                    subtitle: 'Kirim info harga dan cara transfer',
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: _card,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o.brand.toUpperCase(),
                                style: ui(
                                  11,
                                  weight: FontWeight.w800,
                                  color: AppColors.ink2,
                                  letterSpacingEm: .08,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                o.name,
                                style: ui(16, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                info,
                                style: ui(12.5, color: AppColors.ink2),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * .42,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                o.customer,
                                textAlign: TextAlign.right,
                                style: ui(14, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                formatPhone(o.wa),
                                style: mono(12, color: AppColors.ink2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SectionLabel('Rincian harga'),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: MoneyField(
                          label: 'Harga barang',
                          controller: _price,
                          error: _tried && p <= 0 ? 'Isi harganya dulu' : null,
                          onChanged: () => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: AppSpace.x5),
                      Expanded(
                        child: MoneyField(
                          label: 'Fee jastip',
                          controller: _fee,
                          error: _tried && f <= 0 ? 'Isi fee-nya dulu' : null,
                          onChanged: () => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (var i = 0; i < 4; i++) ...[
                        if (i > 0) const SizedBox(width: AppSpace.x3),
                        Expanded(
                          child: PressScale(
                            onTap: () => setState(
                              () => _fee.text = groupThousands(
                                [15, 20, 30, 40][i] * 1000,
                              ),
                            ),
                            child: _FeeChip(
                              '${[15, 20, 30, 40][i]}rb',
                              on: f == [15, 20, 30, 40][i] * 1000,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  DashedBorder(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15.33,
                        vertical: 13.33,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Total yang ditransfer',
                              style: ui(13.5, weight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            rp(p + f),
                            style: mono(19, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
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
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 4),
                          child: Center(
                            child: Text(
                              'Atur rekening',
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
                  if (_repo.accounts.isEmpty)
                    Text(
                      'Belum ada rekening. Ketuk "Atur rekening" untuk menambah.',
                      style: AppText.bodySecondary,
                    )
                  else
                    for (final a in _repo.accounts) ...[
                      PressScale(
                        onTap: () => setState(() => _accountId = a.id),
                        child: AccountPick(a, on: a.id == _account?.id),
                      ),
                      const SizedBox(height: AppSpace.x3),
                    ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Expanded(
                        child: SectionLabel('Pesan WhatsApp', flat: true),
                      ),
                      PressScale(
                        onTap: _copy,
                        child: Container(
                          height: 32,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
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
                  const SizedBox(height: 10),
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
                    child: Text(_message, style: ui(13.5, height: 1.55)),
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
                                onTap: _send,
                                bg: AppColors.tag,
                                fg: AppColors.ink,
                                border: true,
                              ),
                            ),
                            const SizedBox(width: AppSpace.x4),
                            Expanded(
                              flex: 14,
                              child: BottomButton(
                                'Lihat menunggu transfer',
                                onTap: () {
                                  if (widget.onSeeWaiting != null) {
                                    widget.onSeeWaiting!();
                                  } else {
                                    Navigator.of(context).maybePop();
                                  }
                                },
                                bg: AppColors.main,
                                fg: const Color(0xFFFFFFFF),
                              ),
                            ),
                          ],
                        )
                      : BottomButton(
                          'Kirim via WhatsApp',
                          icon: _plane,
                          onTap: _send,
                          bg: AppColors.beli,
                          fg: const Color(0xFFFFFFFF),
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

const _plane = Icons24.send;

final _card = BoxDecoration(
  color: AppColors.tag,
  border: Border.all(color: AppColors.line),
  borderRadius: BorderRadius.circular(AppRadius.card),
);

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.flat = false});
  final String text;

  /// Tanpa jarak atas dan bawah, untuk baris yang tingginya diatur tombol.
  final bool flat;

  @override
  Widget build(BuildContext context) => Padding(
    padding: flat
        ? EdgeInsets.zero
        : const EdgeInsets.only(top: 16, bottom: 10),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 13,
          margin: const EdgeInsets.only(right: 7),
          decoration: BoxDecoration(
            color: AppColors.brand,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Text(
          text.toUpperCase(),
          style: ui(
            11.5,
            weight: FontWeight.w800,
            color: AppColors.main,
            letterSpacingEm: .1,
          ),
        ),
      ],
    ),
  );
}

class _FeeChip extends StatelessWidget {
  const _FeeChip(this.label, {required this.on});
  final String label;
  final bool on;

  @override
  Widget build(BuildContext context) => Container(
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: on ? AppColors.tag : AppColors.chip,
      border: Border.all(
        color: on ? AppColors.main : AppColors.chip,
        width: AppSize.line,
      ),
      borderRadius: BorderRadius.circular(AppRadius.chip),
    ),
    child: Text(label, style: mono(13, weight: FontWeight.w600)),
  );
}

class AccountPick extends StatelessWidget {
  const AccountPick(this.a, {super.key, required this.on});
  final BankAccount a;
  final bool on;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 60),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.tag,
      border: Border.all(
        color: on ? AppColors.main : AppColors.line,
        width: on ? AppSize.line : 1,
      ),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        BankBadge(a.badge, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                a.number,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: mono(14, weight: FontWeight.w600),
              ),
              const SizedBox(height: 1),
              Text('a.n. ${a.holder}', style: ui(12.5, color: AppColors.ink2)),
            ],
          ),
        ),
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? AppColors.main : AppColors.tag,
            border: Border.all(color: AppColors.ink, width: 2),
          ),
        ),
      ],
    ),
  );
}

class BottomButton extends StatelessWidget {
  const BottomButton(
    this.label, {
    super.key,
    required this.onTap,
    required this.bg,
    required this.fg,
    this.border = false,
    this.icon,
  });
  final String? icon;
  final String label;
  final VoidCallback onTap;
  final Color bg;
  final Color fg;
  final bool border;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    child: Container(
      height: AppSize.buttonPrimary,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        border: border ? Border.all(color: AppColors.line) : null,
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            SvgIcon(icon!, size: 20, color: fg),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: ui(
              icon == null ? 15 : 16,
              weight: FontWeight.w800,
              color: fg,
            ),
          ),
        ],
      ),
    ),
  );
}
