import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/press_scale.dart';
import '../../../widgets/svg_icon.dart';
import '../../orders/order.dart';
import '../../orders/widgets/status_badge.dart';

/// Header gelap: "N barang dicari" dan progres.
class ShopHeader extends StatelessWidget {
  const ShopHeader({
    super.key,
    required this.event,
    required this.total,
    required this.done,
    required this.onBack,
    this.waiting = 0,
    this.onPayment,
  });

  final JastipEvent event;
  final int total;
  final int done;
  final VoidCallback onBack;

  /// Jumlah barang menunggu transfer (untuk pil Pembayaran).
  final int waiting;
  final VoidCallback? onPayment;

  @override
  Widget build(BuildContext context) {
    final left = total - done;
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      color: AppColors.ink,
      padding: EdgeInsets.fromLTRB(16, top + 10, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PressScale(
                onTap: onBack,
                semanticLabel: 'Kembali',
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: SvgIcon(
                      Icons24.back,
                      size: 24,
                      color: Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  event.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ui(
                    14,
                    weight: FontWeight.w700,
                    color: const Color(0xFFBDB5A8),
                  ),
                ),
              ),
              if (onPayment != null)
                PressScale(
                  onTap: onPayment,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3A3731),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        waiting > 0 ? 'Pembayaran · $waiting' : 'Pembayaran',
                        style: ui(
                          12.5,
                          weight: FontWeight.w800,
                          color: const Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            left == 0 && total > 0 ? 'Semua beres' : '$left barang dicari',
            style: ui(
              30,
              weight: FontWeight.w800,
              color: const Color(0xFFFFFFFF),
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 8,
              color: const Color(0xFF3A3731),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: total == 0 ? 0 : done / total,
                child: Container(color: const Color(0xFF3FBF7F)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$done dari $total sudah selesai',
            style: ui(
              12.5,
              weight: FontWeight.w600,
              color: const Color(0xFFBDB5A8),
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu brand: judul + progres, lalu kartu-kartu barangnya.
class BrandGroup extends StatelessWidget {
  const BrandGroup({
    super.key,
    required this.brand,
    required this.orders,
    required this.onAda,
    required this.onKosong,
    required this.onBought,
    required this.onRedo,
    this.onSendInfo,
  });

  final String brand;
  final List<Order> orders;
  final ValueChanged<Order> onAda;
  final ValueChanged<Order> onKosong;
  final ValueChanged<Order> onBought;
  final ValueChanged<Order> onRedo;
  final ValueChanged<Order>? onSendInfo;

  @override
  Widget build(BuildContext context) {
    final done = orders
        .where(
          (o) =>
              o.status == OrderStatus.dibeli || o.status == OrderStatus.kosong,
        )
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  brand.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ui(
                    13,
                    weight: FontWeight.w800,
                    color: AppColors.ink,
                    letterSpacingEm: .08,
                  ),
                ),
              ),
              Text(
                '$done/${orders.length}',
                style: mono(12.5, color: AppColors.ink2),
              ),
            ],
          ),
        ),
        for (final o in orders) ...[
          ShopCard(
            key: ValueKey(o.id),
            order: o,
            onAda: () => onAda(o),
            onKosong: () => onKosong(o),
            onBought: () => onBought(o),
            onRedo: () => onRedo(o),
            onSendInfo: onSendInfo == null ? null : () => onSendInfo!(o),
          ),
          const SizedBox(height: AppSpace.x4),
        ],
      ],
    );
  }
}

class ShopCard extends StatelessWidget {
  const ShopCard({
    super.key,
    required this.order,
    required this.onAda,
    required this.onKosong,
    required this.onBought,
    required this.onRedo,
    this.onSendInfo,
  });

  final Order order;
  final VoidCallback onAda;
  final VoidCallback onKosong;
  final VoidCallback onBought;
  final VoidCallback onRedo;
  final VoidCallback? onSendInfo;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final finished =
        o.status == OrderStatus.dibeli || o.status == OrderStatus.kosong;
    final info = [if (o.variant.isNotEmpty) o.variant, o.customer].join(' · ');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.tag,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  o.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.itemName.copyWith(
                    decoration: o.status == OrderStatus.kosong
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.x4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.ink, width: 1.5),
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
                child: Text(o.size, style: AppText.sizeBadge),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.x3),
          Text(
            info,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.meta,
          ),
          const SizedBox(height: AppSpace.x6),
          if (finished)
            Row(
              children: [
                StatusBadge(o.status),
                const Spacer(),
                _Action(label: 'Urungkan', onTap: onRedo, quiet: true),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: o.status == OrderStatus.baru
                      ? _Action(label: 'Ada', onTap: onAda, fill: AppColors.ada)
                      : _Action(
                          label: 'Sudah dibeli',
                          onTap: onBought,
                          fill: AppColors.beli,
                        ),
                ),
                const SizedBox(width: AppSpace.x4),
                Expanded(
                  child: _Action(
                    label: 'Kosong',
                    onTap: onKosong,
                    kosong: true,
                  ),
                ),
              ],
            ),
          if (o.status == OrderStatus.tersedia && onSendInfo != null) ...[
            const SizedBox(height: AppSpace.x4),
            _Action(
              label: o.paid
                  ? 'Sudah transfer · kirim ulang info'
                  : o.infoSentAt == null
                  ? 'Kirim info harga dan transfer'
                  : 'Menunggu transfer · kirim ulang',
              onTap: onSendInfo!,
              quiet: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.onTap,
    this.fill,
    this.kosong = false,
    this.quiet = false,
  });

  final String label;
  final VoidCallback onTap;
  final Color? fill;
  final bool kosong;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final bg = quiet
        ? AppColors.chip
        : kosong
        ? AppColors.kosong
        : fill!;
    final fg = quiet
        ? AppColors.ink
        : kosong
        ? AppColors.kosongInk
        : const Color(0xFFFFFFFF);
    return PressScale(
      onTap: onTap,
      child: Container(
        height: 46,
        padding: quiet ? const EdgeInsets.symmetric(horizontal: 16) : null,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Text(
          label,
          style: ui(14.5, weight: FontWeight.w800, color: fg),
        ),
      ),
    );
  }
}
