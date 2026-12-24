import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/press_scale.dart';
import '../../../widgets/svg_icon.dart';
import '../format.dart';
import '../order.dart';

/// Cara menampilkan titipan: satu kartu per barang, atau per pelanggan.
enum OrderView { customer, brand, item }

/// Header daftar titipan: kembali, nama bazaar + tanggal + jumlah, fee,
/// pilihan tampilan, dan chip filter status dengan jumlahnya.
class OrderHeader extends StatelessWidget {
  const OrderHeader({
    super.key,
    required this.event,
    required this.orders,
    required this.filter,
    required this.onFilter,
    required this.view,
    required this.onView,
    this.onBack,
  });

  final JastipEvent event;
  final List<Order> orders;
  final OrderStatus? filter;
  final ValueChanged<OrderStatus?> onFilter;
  final OrderView view;
  final ValueChanged<OrderView> onView;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final fee = orders
        .where((o) => o.status == OrderStatus.dibeli)
        .fold<int>(0, (s, o) => s + o.fee);
    final customers = {for (final o in orders) o.customerId}.length;
    final items = <(OrderStatus?, String, int)>[
      (null, 'Semua', orders.length),
      for (final s in OrderStatus.values)
        (s, s.label, orders.where((o) => o.status == s).length),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 16, 0),
                child: Row(
                  children: [
                    PressScale(
                      onTap: onBack,
                      semanticLabel: 'Kembali ke daftar bazaar',
                      child: const SizedBox(
                        width: AppSize.tapMin,
                        height: AppSize.tapMin,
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
                    const SizedBox(width: AppSpace.x3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title,
                          ),
                          Text(
                            '${event.dateRange} · ${orders.length} titipan'
                            '${customers == 0 ? '' : ' · $customers pelanggan'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ui(12.5, color: AppColors.ink2),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Fee', style: ui(11, color: AppColors.ink2)),
                        Text(
                          rk(fee),
                          style: mono(
                            16,
                            weight: FontWeight.w600,
                            color: AppColors.beli,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.x6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _ViewSwitch(view: view, onView: onView),
              ),
              const SizedBox(height: AppSpace.x6),
              SizedBox(
                height: AppSize.chip + 12,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpace.x3),
                  itemBuilder: (_, i) {
                    final (s, label, n) = items[i];
                    return _Chip(
                      label: label,
                      count: n,
                      on: s == filter,
                      onTap: () => onFilter(s),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({required this.view, required this.onView});

  final OrderView view;
  final ValueChanged<OrderView> onView;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.segment,
        borderRadius: BorderRadius.circular(AppRadius.box),
      ),
      child: Row(
        children: [
          for (final (v, label) in const [
            (OrderView.customer, 'Per pelanggan'),
            (OrderView.brand, 'Per brand'),
            (OrderView.item, 'Per barang'),
          ]) ...[
            if (v != OrderView.customer) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                selected: v == view,
                child: PressScale(
                  onTap: () => onView(v),
                  child: Container(
                    height: AppSize.tapMin,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: v == view ? AppColors.tag : null,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Text(
                      label,
                      style: ui(
                        14,
                        weight: v == view ? FontWeight.w800 : FontWeight.w700,
                        color: v == view ? AppColors.ink : AppColors.label,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.count,
    required this.on,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = on ? const Color(0xFFFFFFFF) : AppColors.label;
    return PressScale(
      onTap: onTap,
      child: Container(
        height: AppSize.chip,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: on ? AppColors.ink : AppColors.tag,
          border: on ? null : Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        alignment: Alignment.center,
        child: Row(
          children: [
            Text(label, style: AppText.chip.copyWith(color: fg)),
            const SizedBox(width: AppSpace.x3),
            Text('$count', style: AppText.chipCount.copyWith(color: fg)),
          ],
        ),
      ),
    );
  }
}
