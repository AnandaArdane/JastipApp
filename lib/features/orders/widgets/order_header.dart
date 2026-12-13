import 'package:material_ui/material_ui.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../format.dart';
import '../order.dart';
import 'svg_icon.dart';

/// Header layar daftar: tombol kembali, judul event + ringkasan fee yang
/// bisa dibuka (statistik + bar status), kolom cari, dan chip filter.
class OrderHeader extends StatefulWidget {
  const OrderHeader({
    super.key,
    required this.event,
    required this.orders,
    required this.filter,
    required this.onFilter,
    required this.onQuery,
    this.onBack,
  });

  final JastipEvent event;
  final List<Order> orders;
  final OrderStatus? filter;
  final ValueChanged<OrderStatus?> onFilter;
  final ValueChanged<String> onQuery;
  final VoidCallback? onBack;

  @override
  State<OrderHeader> createState() => _OrderHeaderState();
}

class _OrderHeaderState extends State<OrderHeader> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final orders = widget.orders;
    final bought = orders.where((o) => o.status == OrderStatus.dibeli);
    final live = orders.where(
      (o) => o.status != OrderStatus.kosong && o.status != OrderStatus.batal,
    );
    final fee = bought.fold<int>(0, (s, o) => s + o.fee);
    int count(OrderStatus s) => orders.where((o) => o.status == s).length;
    final n = orders.isEmpty ? 1 : orders.length;
    const barOrder = [
      OrderStatus.dibeli,
      OrderStatus.tersedia,
      OrderStatus.baru,
      OrderStatus.kosong,
      OrderStatus.batal,
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Semantics(
                  button: true,
                  label: 'Kembali ke daftar event',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onBack,
                    child: const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: SvgIcon(
                            Icons24.back,
                            size: 22,
                            color: AppColors.ink,
                            strokeWidth: 2.6,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _open = !_open),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 8, 16, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.event.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.title.copyWith(height: 1.2),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${widget.event.dateRange} · ${orders.length} barang',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ui(
                                      12,
                                      weight: FontWeight.w500,
                                      color: AppColors.ink2,
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text('Fee', style: ui(13, color: AppColors.ink2)),
                            const SizedBox(width: AppSpace.x3),
                            Text(
                              rk(fee),
                              style: mono(15, weight: FontWeight.w600),
                            ),
                            const SizedBox(width: AppSpace.x3),
                            AnimatedRotation(
                              turns: _open ? .25 : 0,
                              duration: const Duration(milliseconds: 200),
                              child: const SvgIcon(
                                Icons24.chevronRight,
                                size: 12,
                                color: AppColors.ink2,
                                strokeWidth: 3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            AnimatedSize(
              duration: AppMotion.expand,
              curve: Curves.ease,
              alignment: Alignment.topCenter,
              child: _open
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Stats(
                          values: [
                            (
                              rk(
                                bought.fold<int>(
                                  0,
                                  (s, o) => s + o.price + o.fee,
                                ),
                              ),
                              'Omzet dibeli',
                            ),
                            (rk(fee), 'Fee masuk'),
                            (
                              rk(live.fold<int>(0, (s, o) => s + o.fee)),
                              'Potensi fee',
                            ),
                            (
                              '${orders.map((o) => o.customer).toSet().length}',
                              'Pelanggan',
                            ),
                          ],
                        ),
                        Container(
                          height: 6,
                          margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                          decoration: BoxDecoration(
                            color: AppColors.line,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Row(
                            children: [
                              for (final s in barOrder)
                                if (count(s) > 0)
                                  Expanded(
                                    flex: count(s) * 1000 ~/ n,
                                    child: ColoredBox(
                                      color: s.color,
                                      child: const SizedBox.expand(),
                                    ),
                                  ),
                              if (orders.isEmpty) const Spacer(),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final s in barOrder)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: s.color,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${s.fullLabel} ',
                                      style: ui(11, color: AppColors.ink2),
                                    ),
                                    Text(
                                      '${count(s)}',
                                      style: mono(
                                        11,
                                        weight: FontWeight.w700,
                                        color: AppColors.ink2,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
            _SearchField(onChanged: widget.onQuery),
            _Chips(
              orders: orders,
              selected: widget.filter,
              onSelected: widget.onFilter,
            ),
          ],
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.values});
  final List<(String, String)> values;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.line,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < values.length; i++) ...[
              if (i > 0) const SizedBox(width: 1),
              Expanded(
                child: Container(
                  color: AppColors.tag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(values[i].$1, style: AppText.statValue),
                      Text(values[i].$2, style: AppText.statLabel),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSize.search,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.tag,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          const SvgIcon(
            Icons24.search,
            size: 17,
            color: AppColors.ink2,
            strokeWidth: 2.2,
          ),
          const SizedBox(width: AppSpace.x4),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              style: AppText.search,
              cursorColor: AppColors.ink,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: 'Cari barang, brand, pelanggan',
                hintStyle: AppText.search.copyWith(color: AppColors.ink3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({
    required this.orders,
    required this.selected,
    required this.onSelected,
  });

  final List<Order> orders;
  final OrderStatus? selected;
  final ValueChanged<OrderStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    final items = <(OrderStatus?, String, int)>[
      (null, 'Semua', orders.length),
      for (final s in OrderStatus.values)
        (s, s.fullLabel, orders.where((o) => o.status == s).length),
    ];
    return SizedBox(
      height: AppSize.chip + 10,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpace.x3),
        itemBuilder: (_, i) {
          final (s, label, num) = items[i];
          final on = s == selected;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelected(s),
            child: Container(
              height: AppSize.chip,
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                color: on ? AppColors.ink : AppColors.tag,
                border: Border.all(color: on ? AppColors.ink : AppColors.line),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                children: [
                  Text(
                    label,
                    style: AppText.chip.copyWith(
                      color: on ? const Color(0xFFFFFFFF) : AppColors.ink2,
                    ),
                  ),
                  const SizedBox(width: AppSpace.x3),
                  Text(
                    '$num',
                    style: AppText.chipCount.copyWith(
                      color: on ? const Color(0xFFFFFFFF) : AppColors.ink2,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
