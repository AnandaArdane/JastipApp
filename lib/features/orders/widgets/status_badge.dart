import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../order.dart';

/// Warna dan gaya tiap status (papan opsi A).
class StatusStyle {
  const StatusStyle({
    required this.fg,
    this.fill,
    this.border,
    this.dashed = false,
  });

  final Color fg;
  final Color? fill;
  final Color? border;
  final bool dashed;

  static StatusStyle of(OrderStatus s) => switch (s) {
    OrderStatus.baru => const StatusStyle(
      fg: AppColors.label,
      border: AppColors.ink3,
      dashed: true,
    ),
    OrderStatus.tersedia => const StatusStyle(
      fg: Color(0xFFFFFFFF),
      fill: AppColors.ada,
    ),
    OrderStatus.dibeli => const StatusStyle(
      fg: Color(0xFFFFFFFF),
      fill: AppColors.beli,
    ),
    OrderStatus.kosong => const StatusStyle(
      fg: AppColors.kosongInk,
      fill: AppColors.kosong,
    ),
    OrderStatus.batal => const StatusStyle(
      fg: AppColors.label,
      fill: AppColors.tag,
      border: AppColors.ink3,
    ),
  };
}

/// Stiker status: teks kapital kecil dalam kotak bersudut. Saat status
/// berubah, stiker "menampar" (membesar lalu mengecil).
class StatusBadge extends StatefulWidget {
  const StatusBadge(
    this.status, {
    super.key,
    this.width,
    this.height = 24,
    this.fontSize = 11,
  });

  final OrderStatus status;

  /// Lebar tetap (mis. 96 di lembar ubah status); kosong = sesuai isi.
  final double? width;
  final double height;
  final double fontSize;

  @override
  State<StatusBadge> createState() => _StatusBadgeState();
}

class _StatusBadgeState extends State<StatusBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.slap,
    value: 1,
  );

  @override
  void didUpdateWidget(StatusBadge old) {
    super.didUpdateWidget(old);
    if (old.status != widget.status) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = StatusStyle.of(widget.status);
    final badge = CustomPaint(
      painter: _BadgePainter(st),
      child: Container(
        width: widget.width,
        height: widget.height,
        padding: EdgeInsets.symmetric(
          horizontal: widget.width != null
              ? 0
              : widget.fontSize < 11
              ? 9.33
              : 10.33,
        ),
        alignment: Alignment.center,
        child: Text(
          widget.status.label.toUpperCase(),
          maxLines: 1,
          style: ui(
            widget.fontSize,
            weight: FontWeight.w800,
            color: st.fg,
            letterSpacingEm: .05,
            height: 1,
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _c,
      child: badge,
      builder: (context, child) {
        // Mulai dari 1,35x miring -9° lalu mengendap ke ukuran normal.
        final t = Curves.easeOutBack.transform(_c.value);
        return Opacity(
          opacity: .2 + .8 * _c.value,
          child: Transform.rotate(
            angle: -9 * math.pi / 180 * (1 - t),
            child: Transform.scale(scale: 1.35 - .35 * t, child: child),
          ),
        );
      },
    );
  }
}

class _BadgePainter extends CustomPainter {
  _BadgePainter(this.s);

  final StatusStyle s;

  @override
  void paint(Canvas canvas, Size size) {
    const r = Radius.circular(AppRadius.badge);
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, r);
    if (s.fill != null) canvas.drawRRect(rrect, Paint()..color = s.fill!);
    if (s.border == null) return;
    const w = AppSize.line;
    final p = Paint()
      ..color = s.border!
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    final inner = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(w / 2),
      const Radius.circular(AppRadius.badge - w / 2),
    );
    if (!s.dashed) {
      canvas.drawRRect(inner, p);
      return;
    }
    // Garis putus-putus seperti `border: 1.5px dashed` di CSS.
    for (final m in (Path()..addRRect(inner)).computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, math.min(d + 4.5, m.length)), p);
        d += 4.5 + 3;
      }
    }
  }

  @override
  bool shouldRepaint(_BadgePainter old) => old.s != s;
}
