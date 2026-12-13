import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../format.dart';
import '../order.dart';
import 'status_sticker.dart';

/// Kartu pesanan berbentuk label (.tag di mockup): lubang tali di kiri,
/// garis putus-putus, brand + ukuran, nama + harga, info + stiker status.
class OrderTag extends StatefulWidget {
  const OrderTag({
    super.key,
    required this.order,
    this.onTap,
    this.onStatusTap,
  });

  final Order order;
  final VoidCallback? onTap;
  final VoidCallback? onStatusTap;

  @override
  State<OrderTag> createState() => _OrderTagState();
}

class _OrderTagState extends State<OrderTag> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final struck =
        o.status == OrderStatus.kosong || o.status == OrderStatus.batal;
    final strikeColor = o.status == OrderStatus.kosong
        ? AppColors.kosong
        : AppColors.batal;

    final card = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: Container(
        decoration: BoxDecoration(
          color: _pressed ? AppColors.tagPressed : AppColors.tag,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Stack(
          children: [
            // lubang tali
            Positioned(
              left: 11 - 1,
              top: 13 - 1,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.line, width: 1.5),
                ),
              ),
            ),
            // garis tali putus-putus
            Positioned(
              left: 24 - 1,
              top: 8 - 1,
              bottom: 8 - 1,
              width: 1,
              child: const CustomPaint(painter: _DashedLinePainter()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(30 - 1, 9 - 1, 12 - 1, 9 - 1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          o.brand.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.brand,
                        ),
                      ),
                      const SizedBox(width: AppSpace.x5),
                      _SizeBadge(o.size),
                    ],
                  ),
                  const SizedBox(height: AppSpace.x1),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          o.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.itemName.copyWith(
                            decoration: struck
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: strikeColor,
                            decorationThickness: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.x5),
                      o.price > 0
                          ? Text(rk(o.price), style: AppText.price)
                          : Text(
                              'Harga ?',
                              style: AppText.price.copyWith(
                                fontSize: 13,
                                color: AppColors.ink3,
                              ),
                            ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.x1),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: _Meta(o)),
                      const SizedBox(width: AppSpace.x5),
                      StatusSticker(o.status, onTap: widget.onStatusTap),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return o.status == OrderStatus.batal
        ? Opacity(opacity: .5, child: card)
        : card;
  }
}

class _SizeBadge extends StatelessWidget {
  const _SizeBadge(this.size);
  final String size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.ink, width: 1.5),
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(size, style: AppText.sizeBadge),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.o);
  final Order o;

  static const _gap = WidgetSpan(child: SizedBox(width: AppSpace.x3));

  @override
  Widget build(BuildContext context) {
    const dot = TextSpan(
      text: '·',
      style: TextStyle(color: AppColors.ink3),
    );
    final spans = <InlineSpan>[];
    if (o.needsRefund) {
      spans
        ..add(
          _badge('Refund', const Color(0xFF7A4D00), const Color(0xFFFFF1CC)),
        )
        ..add(_gap);
    } else if (o.showUnpaid) {
      spans
        ..add(_badge('Belum bayar', AppColors.danger, const Color(0xFFFDECEA)))
        ..add(_gap);
    }
    if (o.variant.isNotEmpty) {
      spans
        ..add(TextSpan(text: o.variant))
        ..add(_gap)
        ..add(dot)
        ..add(_gap);
    }
    spans.add(TextSpan(text: o.customer));
    if (o.fee > 0) {
      spans
        ..add(_gap)
        ..add(dot)
        ..add(_gap)
        ..add(
          TextSpan(
            text: '+${rk(o.fee)} fee',
            style: mono(12, color: AppColors.ink2),
          ),
        );
    }
    return Text.rich(
      TextSpan(children: spans),
      maxLines: 1,
      overflow: TextOverflow.clip,
      softWrap: false,
      style: AppText.meta,
    );
  }

  static InlineSpan _badge(String text, Color fg, Color bg) => WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(
        text.toUpperCase(),
        style: ui(
          10.5,
          weight: FontWeight.w800,
          color: fg,
          letterSpacingEm: .05,
          height: 1.3,
        ),
      ),
    ),
  );
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (double y = 0; y < size.height; y += 6) {
      canvas.drawLine(
        Offset(.5, y),
        Offset(.5, (y + 3).clamp(0, size.height)),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter old) => false;
}
