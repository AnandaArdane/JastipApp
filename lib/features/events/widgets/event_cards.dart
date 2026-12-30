import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/press_scale.dart';
import '../../orders/format.dart';
import '../../orders/order.dart';

/// Judul kelompok ("Sedang berlangsung", "Akan datang", "Selesai").
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.first = false});

  /// Judul paling atas lebih rapat ke kolom cari.
  final bool first;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(4, first ? 8 : 14, 4, 12),
    child: Text(
      text.toUpperCase(),
      style: ui(
        12,
        weight: FontWeight.w800,
        color: AppColors.ink2,
        letterSpacingEm: .1,
      ),
    ),
  );
}

const _onDark = AppColors.onMainDim;

/// Kartu gelap bazaar yang sedang berlangsung, dengan progres status.
class LiveEventCard extends StatelessWidget {
  const LiveEventCard({
    super.key,
    required this.event,
    required this.orders,
    required this.today,
    required this.onTap,
  });

  final JastipEvent event;
  final List<Order> orders;
  final DateTime today;
  final VoidCallback onTap;

  static const _segments = [
    (OrderStatus.dibeli, Color(0xFF3FBF7F)),
    (OrderStatus.tersedia, Color(0xFF6E95F0)),
    (OrderStatus.baru, Color(0xFF8A8378)),
    (OrderStatus.kosong, Color(0xFFF6C344)),
  ];

  @override
  Widget build(BuildContext context) {
    final (day, total) = event.dayOfTotal(today);
    final fee = orders
        .where((o) => o.status == OrderStatus.dibeli)
        .fold<int>(0, (s, o) => s + o.fee);
    final todo = orders
        .where(
          (o) =>
              o.status == OrderStatus.baru || o.status == OrderStatus.tersedia,
        )
        .length;
    int count(OrderStatus s) => orders.where((o) => o.status == s).length;
    final head = [
      if (event.organizer.isNotEmpty) event.organizer,
      'Hari $day dari $total',
    ].join(' · ');
    final sub = [
      if (event.venue.isNotEmpty) event.venue,
      event.dateRange,
    ].join(' · ');

    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.main,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        head.toUpperCase(),
                        style: ui(
                          11,
                          weight: FontWeight.w800,
                          color: _onDark,
                          letterSpacingEm: .1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        event.name,
                        style: ui(
                          21,
                          weight: FontWeight.w700,
                          color: AppColors.surface,
                          letterSpacingEm: -.02,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(sub, style: ui(13, color: _onDark)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.x6),
                Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.beli,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFFFFF),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'LIVE',
                        style: ui(
                          11,
                          weight: FontWeight.w800,
                          color: const Color(0xFFFFFFFF),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              height: 6,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0x40FFFFFF),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Row(
                children: [
                  for (final (s, c) in _segments)
                    if (count(s) > 0)
                      Expanded(
                        flex: count(s),
                        child: ColoredBox(
                          color: c,
                          child: const SizedBox.expand(),
                        ),
                      ),
                  // Sisa (batal) dibiarkan sebagai latar.
                  if (count(OrderStatus.batal) > 0)
                    Expanded(
                      flex: count(OrderStatus.batal),
                      child: const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _Stat('${orders.length}', 'titipan')),
                const SizedBox(width: 8),
                Expanded(child: _Stat('$todo', 'masih dicari')),
                const SizedBox(width: 8),
                Expanded(
                  child: _Stat(
                    rk(fee),
                    'fee masuk',
                    color: const Color(0xFF7FE0AE),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, {this.color = const Color(0xFFF5F1EA)});
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: mono(17, weight: FontWeight.w600, color: color),
      ),
      const SizedBox(height: 2),
      Text(label, style: ui(11.5, color: _onDark)),
    ],
  );
}

/// Kartu bazaar biasa: blok tanggal, penyelenggara + nama + info, dan
/// [trailing] (badge H-n atau fee).
class EventRowCard extends StatelessWidget {
  const EventRowCard({
    super.key,
    required this.event,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  final JastipEvent event;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.tag,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    event.dayBlock,
                    style: mono(16, weight: FontWeight.w600),
                  ),
                  Text(
                    event.monthBlock,
                    style: ui(
                      10,
                      weight: FontWeight.w800,
                      color: AppColors.ink2,
                      letterSpacingEm: .08,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (event.organizer.isNotEmpty)
                    Text(
                      event.organizer.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ui(
                        11,
                        weight: FontWeight.w800,
                        color: AppColors.ink2,
                        letterSpacingEm: .08,
                      ),
                    ),
                  const SizedBox(height: 3),
                  Text(
                    event.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ui(
                      16,
                      weight: FontWeight.w700,
                      letterSpacingEm: -.01,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ui(12.5, color: AppColors.ink2),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.x6),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// Badge "H-12" di kartu Akan datang.
class DaysBadge extends StatelessWidget {
  const DaysBadge(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    height: 26,
    padding: const EdgeInsets.symmetric(horizontal: 9),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.knownBg,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: mono(12, weight: FontWeight.w600, color: AppColors.knownInk),
    ),
  );
}

/// Fee di kartu Selesai.
class FeeLabel extends StatelessWidget {
  const FeeLabel(this.fee, {super.key});
  final int fee;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(
        rk(fee),
        style: mono(15, weight: FontWeight.w600, color: AppColors.beli),
      ),
      const SizedBox(height: 1),
      Text('fee', style: ui(11, color: AppColors.ink2)),
    ],
  );
}
