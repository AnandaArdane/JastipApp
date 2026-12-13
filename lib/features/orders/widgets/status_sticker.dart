import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../order.dart';
import 'svg_icon.dart';

/// Stiker status (.stk di mockup): miring -3°, huruf kapital, ikon kecil.
class StatusSticker extends StatelessWidget {
  const StatusSticker(this.status, {super.key, this.onTap});

  final OrderStatus status;

  /// Kalau diisi, stiker jadi tombol (min lebar 44) untuk ubah status.
  final VoidCallback? onTap;

  static const _kosongA = AppColors.kosong;
  static const _kosongB = Color(0xFFF0B930);

  @override
  Widget build(BuildContext context) {
    final s = status;
    final Color fg = switch (s) {
      OrderStatus.baru => AppColors.ink2,
      OrderStatus.tersedia || OrderStatus.dibeli => const Color(0xFFFFFFFF),
      OrderStatus.kosong => AppColors.kosongInk,
      OrderStatus.batal => const Color(0xFF55554F),
    };
    final bool flat = s == OrderStatus.baru || s == OrderStatus.batal;

    final Color? bg = switch (s) {
      OrderStatus.tersedia => AppColors.ada,
      OrderStatus.dibeli => AppColors.beli,
      OrderStatus.batal => const Color(0xFFFFFFFF),
      _ => null,
    };

    Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SvgIcon(s.iconSvg, size: 10, color: fg, strokeWidth: 3.4),
        const SizedBox(width: AppSpace.x2),
        Text(
          s.label.toUpperCase(),
          style: ui(
            10.5,
            weight: FontWeight.w800,
            color: fg,
            letterSpacingEm: .07,
            height: 1,
          ).copyWith(fontFeatures: const []),
        ),
      ],
    );

    Widget box = CustomPaint(
      painter: _StickerPainter(
        fill: bg,
        stripes: s == OrderStatus.kosong,
        border: switch (s) {
          OrderStatus.baru => AppColors.ink3,
          OrderStatus.batal => AppColors.batal,
          _ => null,
        },
        dashed: s == OrderStatus.baru,
        shadow: !flat,
      ),
      child: Container(
        height: 22,
        constraints: BoxConstraints(
          minWidth: onTap != null ? AppSize.tapMin : 0,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 7),
        alignment: Alignment.center,
        child: content,
      ),
    );

    if (s != OrderStatus.baru) {
      box = Transform.rotate(angle: -3 * math.pi / 180, child: box);
    }
    if (onTap == null) return box;
    return Semantics(
      button: true,
      label: 'Status ${s.fullLabel}, ketuk untuk ubah',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: box,
      ),
    );
  }
}

class _StickerPainter extends CustomPainter {
  _StickerPainter({
    required this.fill,
    required this.stripes,
    required this.border,
    required this.dashed,
    required this.shadow,
  });

  final Color? fill;
  final bool stripes;
  final Color? border;
  final bool dashed;
  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(AppRadius.xs),
    );

    if (shadow) {
      canvas.drawRRect(
        rrect.shift(const Offset(0, 1)),
        Paint()..color = const Color(0x1F000000),
      );
    }
    if (stripes) {
      // repeating-linear-gradient(135deg, A 0 6px, B 6px 12px)
      const d = 12 / 1.4142135623730951;
      final paint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            StatusSticker._kosongA,
            StatusSticker._kosongA,
            StatusSticker._kosongB,
            StatusSticker._kosongB,
          ],
          stops: [0, .5, .5, 1],
          tileMode: TileMode.repeated,
        ).createShader(Rect.fromLTWH(0, 0, d, d));
      canvas.drawRRect(rrect, paint);
    } else if (fill != null) {
      canvas.drawRRect(rrect, Paint()..color = fill!);
    }

    if (border != null) {
      const w = 1.5;
      final p = Paint()
        ..color = border!
        ..style = PaintingStyle.stroke
        ..strokeWidth = w;
      final inner = RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(w / 2),
        const Radius.circular(AppRadius.xs - w / 2),
      );
      if (!dashed) {
        canvas.drawRRect(inner, p);
      } else {
        final path = Path()..addRRect(inner);
        for (final m in path.computeMetrics()) {
          var d = 0.0;
          while (d < m.length) {
            canvas.drawPath(m.extractPath(d, math.min(d + 4.5, m.length)), p);
            d += 4.5 + 3;
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_StickerPainter old) =>
      old.fill != fill ||
      old.stripes != stripes ||
      old.border != border ||
      old.dashed != dashed ||
      old.shadow != shadow;
}
