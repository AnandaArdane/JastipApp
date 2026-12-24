import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/press_scale.dart';
import '../../../widgets/svg_icon.dart';
import '../customer_groups.dart';
import '../format.dart';
import '../order.dart';
import 'status_badge.dart';

/// Kartu satu pelanggan (papan F1): nama + total barang Dibeli, daftar
/// barangnya, lalu rincian harga + fee dan ikon WhatsApp. Ketuk nama untuk
/// membuka atau menutup.
class CustomerCard extends StatelessWidget {
  const CustomerCard({
    super.key,
    required this.group,
    required this.open,
    required this.onToggle,
    required this.onOrder,
    required this.onChatWa,
    this.onBill,
    this.onPaid,
    this.onRefund,
  });

  /// Aksi pembayaran per pelanggan. Kosong (null) di tampilan per brand.
  final VoidCallback? onBill;
  final VoidCallback? onPaid;
  final VoidCallback? onRefund;

  final CustomerGroup group;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<Order> onOrder;
  final VoidCallback onChatWa;

  bool get brandMode => group.brand != null;

  (String, Color, Color)? get _pill {
    final g = group;
    if (g.refunds.isNotEmpty) {
      return (
        'Refund ${rkTotal(g.refundTotal)}',
        AppColors.warnBg,
        AppColors.kosongInk,
      );
    }
    if (g.billable.isNotEmpty) {
      return g.allBilled
          ? ('Menunggu transfer', AppColors.warnBg, const Color(0xFF7A5600))
          : ('Belum ditagih', AppColors.chip, AppColors.label);
    }
    if (g.needPrice.isNotEmpty) {
      return ('Harga belum lengkap', AppColors.chip, AppColors.label);
    }
    if (g.hasPaid) {
      return (
        'Sudah transfer',
        const Color(0xFFE2F4EC),
        const Color(0xFF0A6B46),
      );
    }
    return null;
  }

  Widget _btn(
    String label,
    VoidCallback? onTap,
    Color bg,
    Color fg, {
    Color? border,
  }) {
    return Expanded(
      child: PressScale(
        onTap: onTap ?? () {},
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            border: border == null ? null : Border.all(color: border),
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          child: Text(
            label,
            style: ui(14, weight: FontWeight.w800, color: fg),
          ),
        ),
      ),
    );
  }

  Widget _actions() {
    final g = group;
    final buttons = <Widget>[];
    if (g.refunds.isNotEmpty) {
      buttons.add(
        _btn(
          'Kirim refund ${rkTotal(g.refundTotal)}',
          onRefund,
          AppColors.ink,
          const Color(0xFFFFFFFF),
        ),
      );
    } else if (g.billable.isNotEmpty) {
      buttons
        ..add(
          _btn(
            g.allBilled ? 'Ingatkan' : 'Tagih ${rkTotal(g.billableTotal)}',
            onBill,
            g.allBilled ? AppColors.tag : AppColors.beli,
            g.allBilled ? AppColors.ink : const Color(0xFFFFFFFF),
            border: g.allBilled ? AppColors.line : null,
          ),
        )
        ..add(const SizedBox(width: AppSpace.x4))
        ..add(
          _btn(
            'Sudah transfer',
            onPaid,
            const Color(0xFFE0A800),
            AppColors.kosongInk,
          ),
        );
    } else if (g.needPrice.isNotEmpty) {
      buttons.add(
        _btn(
          'Isi harga ${g.needPrice.length} barang',
          () => onOrder(g.needPrice.first),
          AppColors.ink,
          const Color(0xFFFFFFFF),
        ),
      );
    }
    if (buttons.isEmpty) return const SizedBox.shrink();
    // Sebagian barang belum ada harga: tidak ikut ditagih, jadi beri petunjuk.
    final hint = g.billable.isNotEmpty && g.needPrice.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: buttons),
          if (hint)
            PressScale(
              onTap: () => onOrder(g.needPrice.first),
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${g.needPrice.length} barang belum ada harga atau fee, '
                  'belum ikut ditagih. Ketuk untuk mengisi.',
                  style: ui(
                    12.5,
                    weight: FontWeight.w700,
                    color: AppColors.warnInk,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.tag,
        borderRadius: BorderRadius.circular(18),
      ),
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _head(),
          if (!brandMode) _actions(),
          if (open) ...[
            for (final o in group.shown)
              _ItemRow(
                key: ValueKey(o.id),
                order: o,
                onTap: () => onOrder(o),
                showCustomer: brandMode,
              ),
            if (!brandMode || group.bought.isNotEmpty) _foot(),
          ],
        ],
      ),
    );
  }

  Widget _head() => Semantics(
    expanded: open,
    child: PressScale(
      onTap: onToggle,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title,
                  ),
                  const SizedBox(height: AppSpace.x1),
                  Text(group.summary, style: ui(13, color: AppColors.label)),
                  if (!brandMode && _pill != null) ...[
                    const SizedBox(height: AppSpace.x3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _pill!.$2,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _pill!.$1,
                        style: ui(
                          11.5,
                          weight: FontWeight.w800,
                          color: _pill!.$3,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (group.bought.isNotEmpty) ...[
              const SizedBox(width: AppSpace.x5),
              Text(
                rkTotal(group.price + group.fee),
                style: mono(17, weight: FontWeight.w600, color: AppColors.beli),
              ),
            ],
            const SizedBox(width: AppSpace.x5),
            AnimatedRotation(
              turns: open ? .5 : 0,
              duration: AppMotion.slap,
              child: const SvgIcon(
                Icons24.chevronDown,
                size: 18,
                color: AppColors.label,
                strokeWidth: 2.6,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _foot() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: const BoxDecoration(
      color: AppColors.cardFoot,
      border: Border(top: BorderSide(color: AppColors.rowLine)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            group.bought.isEmpty
                ? (brandMode ? '' : formatPhone(group.wa))
                : 'Dibeli: harga ${rkTotal(group.price)} + fee ${rkTotal(group.fee)}',
            style: ui(13, color: AppColors.label),
          ),
        ),
        if (!brandMode) ...[
          const SizedBox(width: AppSpace.x5),
          PressScale(
            onTap: onChatWa,
            semanticLabel: 'Chat WA ${group.name}',
            child: Container(
              width: 48,
              height: AppSize.tapMin,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.waBg,
                borderRadius: BorderRadius.circular(AppRadius.input),
              ),
              child: const SvgIcon(
                Icons24.whatsapp,
                size: 22,
                color: AppColors.waInk,
                strokeWidth: 2.2,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    super.key,
    required this.order,
    required this.onTap,
    this.showCustomer = false,
  });

  final bool showCustomer;
  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final struck =
        o.status == OrderStatus.kosong || o.status == OrderStatus.batal;
    return PressScale(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ui(15, weight: FontWeight.w700).copyWith(
                      decoration: struck ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: AppSpace.x1),
                  Text(
                    [
                      if (showCustomer) o.customer else o.brand,
                      o.variant,
                      o.size,
                    ].where((s) => s.trim().isNotEmpty).join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ui(12.5, color: AppColors.ink2),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.x5),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                o.price > 0
                    ? Text(
                        rk(o.price),
                        style: mono(14.5, weight: FontWeight.w600),
                      )
                    : Text(
                        'Harga belum',
                        style: ui(
                          12,
                          weight: FontWeight.w700,
                          color: AppColors.warnInk,
                        ),
                      ),
                const SizedBox(height: 5),
                StatusBadge(o.status, height: 22, fontSize: 10.5),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
