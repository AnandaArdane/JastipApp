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
  });

  final CustomerGroup group;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<Order> onOrder;
  final VoidCallback onChatWa;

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
          if (open) ...[
            for (final o in group.shown)
              _ItemRow(key: ValueKey(o.id), order: o, onTap: () => onOrder(o)),
            _foot(),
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
                ? formatPhone(group.wa)
                : 'Dibeli: harga ${rkTotal(group.price)} + fee ${rkTotal(group.fee)}',
            style: ui(13, color: AppColors.label),
          ),
        ),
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
    ),
  );
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({super.key, required this.order, required this.onTap});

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
                      o.brand,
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
