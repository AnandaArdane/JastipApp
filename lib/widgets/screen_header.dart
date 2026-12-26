import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'press_scale.dart';
import 'svg_icon.dart';

/// Baris judul layar seperti di mockup: panah kembali, judul 20px, dan
/// keterangan kecil di bawahnya. Dipasang di dalam padding samping 16.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.gap = 4,
    this.trailing,
  });

  final String title;
  final String subtitle;

  /// Jarak antara tombol kembali dan judul.
  final double gap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      PressScale(
        onTap: () => Navigator.of(context).maybePop(),
        semanticLabel: 'Kembali',
        // Tombol 44px di mockup menjorok 10px ke kiri, jadi tersisa 34px.
        child: SizedBox(
          width: 34 + gap,
          height: 44,
          child: const Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.only(left: 1),
              child: SvgIcon(
                Icons24.back,
                size: 22,
                color: AppColors.ink,
                weight: IconWeight.strong,
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: ui(20, weight: FontWeight.w800, letterSpacingEm: -.02),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ui(12.5, color: AppColors.ink2),
            ),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}
