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
    required this.onFillPrice,
    required this.onChatWa,
    this.onBill,
    this.onPaid,
    this.onRefund,
    this.onShop,
  });

  /// Aksi pembayaran per pelanggan. Kosong (null) di tampilan per brand.
  final VoidCallback? onBill;
  final VoidCallback? onPaid;
  final VoidCallback? onRefund;
  final VoidCallback? onShop;

  final CustomerGroup group;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<Order> onOrder;
  final ValueChanged<Order> onFillPrice;
  final VoidCallback onChatWa;

  bool get brandMode => group.brand != null;

  (String, Color, Color)? get _pill {
    final g = group;
    if (g.refunds.isNotEmpty) {
      return (
        'Refund ${rkTotal(g.refundTotal)}',
        AppColors.dangerBg,
        AppColors.danger,
      );
    }
    if (g.billable.isNotEmpty) {
      return g.allBilled
          ? ('Menunggu transfer', AppColors.warnBg, const Color(0xFF7A5600))
          : ('Belum ditagih', AppColors.chip, AppColors.label);
    }
    if (g.hasPaid) {
      return (
        'Sudah transfer',
        const Color(0xFFE2F4EC),
        const Color(0xFF0A6B46),
      );
    }
    if (g.needPrice.isNotEmpty) {
      return ('Belum ditagih', AppColors.chip, AppColors.label);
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
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            border: border == null ? null : Border.all(color: border),
            borderRadius: BorderRadius.circular(AppRadius.input),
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
          AppColors.brand,
          AppColors.onBrand,
        ),
      );
    } else if (g.billable.isNotEmpty) {
      final paid = _btn(
        'Sudah transfer',
        onPaid,
        g.allBilled ? const Color(0xFFE0A800) : AppColors.tag,
        g.allBilled ? AppColors.kosongInk : AppColors.ink,
        border: g.allBilled ? null : AppColors.line,
      );
      final bill = _btn(
        g.allBilled ? 'Ingatkan' : 'Tagih ${rp(g.billableTotal)}',
        onBill,
        g.allBilled ? AppColors.tag : AppColors.main,
        g.allBilled ? AppColors.ink : const Color(0xFFFFFFFF),
        border: g.allBilled ? AppColors.line : null,
      );
      buttons.addAll([
        g.allBilled ? paid : bill,
        const SizedBox(width: AppSpace.x4),
        g.allBilled ? bill : paid,
      ]);
    } else if (g.toShop) {
      buttons.add(
        _btn(
          'Belanja barangnya',
          onShop,
          AppColors.mainDeep,
          const Color(0xFFFFFFFF),
        ),
      );
    } else if (g.needPrice.isNotEmpty) {
      buttons.add(
        _btn(
          'Isi harga ${g.needPrice.length} barang',
          () => onFillPrice(g.needPrice.first),
          AppColors.slate,
          const Color(0xFFFFFFFF),
        ),
      );
    }
    if (buttons.isEmpty) return const SizedBox.shrink();
    // Sebagian barang belum ada harga: tidak ikut ditagih, jadi beri petunjuk.
    final hint = g.needPrice.isNotEmpty && (g.billable.isNotEmpty || g.toShop);
    return Container(
      color: AppColors.cardFoot,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: buttons),
          if (hint)
            PressScale(
              onTap: () => onFillPrice(g.needPrice.first),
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
      padding: const EdgeInsets.all(1),
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _head(),
          if (open) ...[
            for (final o in group.shown)
              _ItemRow(
                key: ValueKey(o.id),
                order: o,
                onTap: () => onOrder(o),
                showCustomer: brandMode,
              ),
            if (!brandMode || group.bought.isNotEmpty) _foot(),
            if (!brandMode) _actions(),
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
        color: AppColors.main,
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
                    style: AppText.title.copyWith(
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                  const SizedBox(height: AppSpace.x1),
                  Text(
                    group.summary,
                    style: ui(13, color: AppColors.onMainDim),
                  ),
                ],
              ),
            ),
            if (group.bought.isNotEmpty) ...[
              const SizedBox(width: AppSpace.x5),
              Text(
                rkTotal(group.price + group.fee),
                style: mono(
                  17,
                  weight: FontWeight.w600,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
            ],
            const SizedBox(width: AppSpace.x5),
            AnimatedRotation(
              turns: open ? .5 : 0,
              duration: AppMotion.slap,
              child: const SvgIcon(
                Icons24.chevronDown,
                size: 18,
                color: Color(0xFFFFFFFF),
                weight: IconWeight.strong,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _foot() => Container(
    constraints: const BoxConstraints(minHeight: 44),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: const BoxDecoration(
      color: AppColors.cardFoot,
      border: Border(top: BorderSide(color: AppColors.rowLine)),
    ),
    child: Row(
      children: [
        if (!brandMode && _pill != null) ...[
          Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: _pill!.$2,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _pill!.$3,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  _pill!.$1,
                  style: ui(11.5, weight: FontWeight.w800, color: _pill!.$3),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.x5),
        ],
        Expanded(
          child: Text(
            !brandMode && group.billable.isNotEmpty
                ? 'Total ${rkTotal(group.billableTotal)}'
                : group.bought.isEmpty
                ? (brandMode ? '' : formatPhone(group.wa))
                : brandMode
                ? 'Dibeli: harga ${rkTotal(group.price)} + fee ${rkTotal(group.fee)}'
                : 'Harga ${rkTotal(group.price)} + fee ${rkTotal(group.fee)}',
            textAlign: brandMode || _pill == null
                ? TextAlign.left
                : TextAlign.right,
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
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.waBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const SvgIcon(
                Icons24.chat,
                size: 18,
                color: AppColors.waInk,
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
        // Di mockup baris per pelanggan 81px, per brand 66px.
        constraints: BoxConstraints(minHeight: showCustomer ? 62 : 81),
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
                          color: const Color(0xFF7A5600),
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
