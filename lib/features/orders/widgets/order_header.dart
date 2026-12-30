import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/dashed_border.dart';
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
    this.onPayment,
  });

  final JastipEvent event;
  final List<Order> orders;
  final OrderStatus? filter;
  final ValueChanged<OrderStatus?> onFilter;
  final OrderView view;
  final ValueChanged<OrderView> onView;
  final VoidCallback? onBack;
  final VoidCallback? onPayment;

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
        color: AppColors.main,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 14),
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
                            color: Color(0xFFFFFFFF),
                            weight: IconWeight.strong,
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
                            style: AppText.title.copyWith(
                              color: const Color(0xFFFFFFFF),
                            ),
                          ),
                          Text(
                            '${event.dateRange} · ${orders.length} titipan'
                            '${customers == 0 ? '' : ' · $customers pelanggan'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ui(12.5, color: AppColors.onMainDim),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Fee', style: ui(11, color: AppColors.onMainDim)),
                        Text(
                          fee == 0 ? '0rb' : rkTotal(fee),
                          style: mono(
                            16,
                            weight: FontWeight.w600,
                            color: const Color(0xFFFFFFFF),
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
              Container(
                height: AppSize.chip + 12,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(bottom: 12),
                  itemCount: items.length + (onPayment == null ? 0 : 1),
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpace.x3),
                  itemBuilder: (_, i) {
                    if (i == items.length) return _PaymentChip(onPayment!);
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
    // Lebar mengikuti panjang teks, seperti `flex: 1 1 auto` di mockup.
    const flex = {
      OrderView.customer: 1331,
      OrderView.brand: 1005,
      OrderView.item: 1084,
    };
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0x26FFFFFF),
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
              flex: flex[v]!,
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
                        color: v == view ? AppColors.main : AppColors.mainTint,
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

class _PaymentChip extends StatelessWidget {
  const _PaymentChip(this.onTap);
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    child: DashedBorder(
      radius: AppRadius.chip,
      color: const Color(0xFFFFFFFF),
      child: Container(
        height: AppSize.chip,
        padding: const EdgeInsets.symmetric(horizontal: 13.5),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Pembayaran',
              style: ui(
                13,
                weight: FontWeight.w800,
                color: const Color(0xFFFFFFFF),
              ),
            ),
            const SizedBox(width: 2),
            const SvgIcon(
              Icons24.chevronRight,
              size: 14,
              color: Color(0xFFFFFFFF),
              weight: IconWeight.strong,
            ),
          ],
        ),
      ),
    ),
  );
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
    final fg = on ? AppColors.onBrand : AppColors.label;
    return PressScale(
      onTap: onTap,
      child: Container(
        height: AppSize.chip,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: on ? AppColors.brand : AppColors.tag,
          border: on ? null : Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        alignment: Alignment.center,
        child: Row(
          children: [
            Text(label, style: AppText.chip.copyWith(color: fg)),
            const SizedBox(width: 2.34),
            Text('$count', style: AppText.chipCount.copyWith(color: fg)),
          ],
        ),
      ),
    );
  }
}
