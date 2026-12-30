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
    this.band = true,
  });

  /// Pita hijau di belakang judul, selebar layar (menembus padding 16 dan
  /// jarak atas). Matikan kalau pembungkusnya sudah berwarna hijau sendiri.
  final bool band;

  final String title;
  final String subtitle;

  /// Jarak antara tombol kembali dan judul.
  final double gap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final row = Row(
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
                  color: Color(0xFFFFFFFF),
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
                style: ui(
                  20,
                  weight: FontWeight.w800,
                  letterSpacingEm: -.02,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ui(12.5, color: AppColors.onMainDim),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
    if (!band) return row;
    final top = MediaQuery.paddingOf(context).top + 10;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -AppSpace.screenH,
          right: -AppSpace.screenH,
          top: -top,
          bottom: 0,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.main,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
          ),
        ),
        Padding(padding: const EdgeInsets.only(bottom: 16), child: row),
      ],
    );
  }
}
