import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/press_scale.dart';
import '../../../widgets/svg_icon.dart';
import '../format.dart';
import '../order.dart';
import 'status_badge.dart';

/// Isi sheet detail titipan: ringkasan, pelanggan + Chat WA, lima pilihan
/// status, toggle Sudah bayar, Hapus dan Selesai.
class OrderDetailSheet extends StatelessWidget {
  const OrderDetailSheet({
    super.key,
    required this.order,
    required this.showPriceHint,
    required this.onStatus,
    required this.onPaid,
    required this.onChatWa,
    required this.onFillPrice,
    required this.onDelete,
    required this.onEdit,
    required this.onClose,
    this.onSendInfo,
  });

  final Order order;

  /// Tampilkan banner "Harga dan fee belum diisi" (setelah gagal Dibeli).
  final bool showPriceHint;
  final ValueChanged<OrderStatus> onStatus;
  final ValueChanged<bool> onPaid;
  final VoidCallback onChatWa;
  final VoidCallback onFillPrice;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onClose;

  /// Kirim info harga dan transfer lewat WA (hanya untuk status Ada).
  final VoidCallback? onSendInfo;

  String get _priceLine => order.price > 0
      ? (order.fee > 0
            ? '${rp(order.price)} + fee ${rk(order.fee)}'
            : rp(order.price))
      : 'Harga belum diisi';

  @override
  Widget build(BuildContext context) {
    final o = order;
    final sub = [
      if (o.variant.isNotEmpty) o.variant,
      'Ukuran ${o.size}',
      _priceLine,
    ].join(' · ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(o.brand.toUpperCase(), style: AppText.brand),
        const SizedBox(height: 2),
        Text(
          o.name,
          style: ui(20, weight: FontWeight.w700, letterSpacingEm: -.02),
        ),
        const SizedBox(height: 2),
        Text(sub, style: ui(13, color: AppColors.label)),
        const SizedBox(height: AppSpace.x6),
        _Box(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(o.customer, style: ui(15, weight: FontWeight.w700)),
                    if (o.wa.isNotEmpty)
                      Text(
                        formatPhone(o.wa),
                        style: mono(12.5, color: AppColors.ink2),
                      ),
                  ],
                ),
              ),
              PressScale(
                onTap: onChatWa,
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.beli,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                  child: Text(
                    'Chat WA',
                    style: ui(
                      13,
                      weight: FontWeight.w800,
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.x6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.box),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(AppRadius.box),
            ),
            child: Column(
              children: [
                for (var i = 0; i < OrderStatus.values.length; i++)
                  _StatusRow(
                    status: OrderStatus.values[i],
                    selected: o.status == OrderStatus.values[i],
                    first: i == 0,
                    onTap: () => onStatus(OrderStatus.values[i]),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.x6),
        _PaidRow(paid: o.paid, onChanged: onPaid),
        if (showPriceHint && o.needsPrice) ...[
          const SizedBox(height: AppSpace.x6),
          PressScale(
            onTap: onFillPrice,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.warnBg,
                borderRadius: BorderRadius.circular(AppRadius.input),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Harga dan fee belum diisi. Isi dulu untuk Dibeli',
                      style: ui(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppColors.kosongInk,
                      ),
                    ),
                  ),
                  Text(
                    'Isi',
                    style: ui(
                      13.5,
                      weight: FontWeight.w800,
                      color: AppColors.kosongInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (o.status == OrderStatus.tersedia && onSendInfo != null) ...[
          const SizedBox(height: AppSpace.x6),
          PressScale(
            onTap: onSendInfo,
            child: Container(
              height: AppSize.buttonSecondary,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: Text(
                o.infoSentAt == null
                    ? 'Kirim info harga dan transfer'
                    : o.paid
                    ? 'Kirim ulang info'
                    : 'Menunggu transfer · kirim ulang',
                style: ui(
                  14.5,
                  weight: FontWeight.w800,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpace.x6),
        Row(
          children: [
            PressScale(
              onTap: onDelete,
              semanticLabel: 'Hapus titipan',
              child: Container(
                width: 54,
                height: AppSize.buttonSecondary,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(AppRadius.box),
                ),
                child: const SvgIcon(
                  Icons24.trash,
                  size: 18,
                  color: AppColors.danger,
                  strokeWidth: 2.2,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.x4),
            Expanded(
              child: PressScale(
                onTap: onEdit,
                child: Container(
                  height: AppSize.buttonSecondary,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.tag,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(AppRadius.box),
                  ),
                  child: Text('Edit', style: ui(15, weight: FontWeight.w800)),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.x4),
            Expanded(
              child: PressScale(
                onTap: onClose,
                child: Container(
                  height: AppSize.buttonSecondary,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(AppRadius.box),
                  ),
                  child: Text(
                    'Selesai',
                    style: ui(
                      15,
                      weight: FontWeight.w800,
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.child, required this.padding});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.tag,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(AppRadius.box),
    ),
    child: child,
  );
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.status,
    required this.selected,
    required this.first,
    required this.onTap,
  });

  final OrderStatus status;
  final bool selected;
  final bool first;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      semanticLabel: 'Ubah status jadi ${status.label}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.tag,
          border: first
              ? null
              : const Border(top: BorderSide(color: AppColors.rowLine)),
        ),
        child: Row(
          children: [
            StatusBadge(status, width: 96, height: 26),
            const SizedBox(width: AppSpace.x6),
            Expanded(
              child: Text(
                status.description,
                style: ui(13, color: AppColors.label),
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.ink : AppColors.tag,
                border: Border.all(color: AppColors.grab, width: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Toggle "Sudah bayar": dipakai untuk menentukan refund barang Kosong/Batal.
class _PaidRow extends StatelessWidget {
  const _PaidRow({required this.paid, required this.onChanged});

  final bool paid;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => onChanged(!paid),
      semanticLabel: 'Sudah bayar',
      child: _Box(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sudah bayar', style: ui(14, weight: FontWeight.w700)),
                  Text(
                    'Dipakai untuk refund kalau Kosong atau Batal',
                    style: ui(12, color: AppColors.ink2),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.x4),
            AnimatedContainer(
              duration: AppMotion.press,
              width: 46,
              height: 28,
              padding: const EdgeInsets.all(3),
              alignment: paid ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: paid ? AppColors.beli : AppColors.chip,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFFFFF),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
