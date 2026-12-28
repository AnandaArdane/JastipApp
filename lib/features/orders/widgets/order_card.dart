import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/press_scale.dart';
import '../format.dart';
import '../order.dart';
import 'status_badge.dart';

const _wide = TextStyle(letterSpacing: 3.8);

/// Kartu titipan di daftar: brand + ukuran, nama + harga, variasi · pelanggan
/// + status. Ketuk membuka lembar detail.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, this.onTap});

  final Order order;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final struck =
        o.status == OrderStatus.kosong || o.status == OrderStatus.batal;

    final card = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                  o.brand.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.brand,
                ),
              ),
              const SizedBox(width: AppSpace.x4),
              _SizeBadge(o.size),
            ],
          ),
          const SizedBox(height: AppSpace.x3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  o.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.itemName.copyWith(
                    decoration: struck ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.x5),
              o.price > 0
                  ? Text(rk(o.price), style: AppText.price)
                  : const _NoPrice(),
            ],
          ),
          const SizedBox(height: AppSpace.x3),
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      if (o.variant.isNotEmpty) ...[
                        TextSpan(text: o.variant),
                        // Spasi di sekitar titik dilebarkan, seperti mockup.
                        const TextSpan(text: ' ', style: _wide),
                        const TextSpan(text: '·'),
                        const TextSpan(text: ' ', style: _wide),
                      ],
                      TextSpan(text: o.customer),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.meta,
                ),
              ),
              const SizedBox(width: AppSpace.x4),
              StatusBadge(o.status),
            ],
          ),
          if (o.note.isNotEmpty) ...[
            const SizedBox(height: AppSpace.x3),
            Text(
              o.note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.meta.copyWith(fontStyle: FontStyle.italic),
            ),
          ],
        ],
      ),
    );

    return PressScale(
      onTap: onTap,
      child: o.status == OrderStatus.batal
          ? Opacity(opacity: .55, child: card)
          : card,
    );
  }
}

class _SizeBadge extends StatelessWidget {
  const _SizeBadge(this.size);
  final String size;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 19.33,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.ink, width: AppSize.line),
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(size, style: AppText.sizeBadge),
    );
  }
}

class _NoPrice extends StatelessWidget {
  const _NoPrice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.warnBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'Harga belum',
        style: ui(12.5, weight: FontWeight.w700, color: AppColors.warnInk),
      ),
    );
  }
}
