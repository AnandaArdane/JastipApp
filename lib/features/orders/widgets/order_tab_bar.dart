import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import 'svg_icon.dart';

enum OrderTab { orders, shop, customers, report }

/// Tab bar bawah + tombol tambah oranye (.tabbar di mockup).
class OrderTabBar extends StatelessWidget {
  const OrderTabBar({super.key, required this.current, this.onTab, this.onAdd});

  final OrderTab current;
  final ValueChanged<OrderTab>? onTab;
  final VoidCallback? onAdd;

  static const _tabs = [
    (OrderTab.orders, 'Pesanan', Icons24.tabOrders),
    (OrderTab.shop, 'Belanja', Icons24.tabShop),
    (OrderTab.customers, 'Pelanggan', Icons24.tabCustomers),
    (OrderTab.report, 'Laporan', Icons24.tabReport),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.fromLTRB(14, 8, 14, bottom < 10 ? 10 : bottom),
          decoration: const BoxDecoration(
            color: Color(0xF0F4F4F1),
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              for (final (tab, label, icon) in _tabs) ...[
                Expanded(
                  child: _TabButton(
                    label: label,
                    icon: icon,
                    on: tab == current,
                    dark: tab == OrderTab.shop && tab == current,
                    onTap: onTab == null ? null : () => onTab!(tab),
                  ),
                ),
                const SizedBox(width: AppSpace.x3),
              ],
              Semantics(
                button: true,
                label: 'Tambah pesanan',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onAdd,
                  child: Container(
                    width: 56,
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xB3FF4F1F),
                          offset: Offset(0, 6),
                          blurRadius: 16,
                          spreadRadius: -6,
                        ),
                      ],
                    ),
                    child: const SvgIcon(
                      Icons24.add,
                      size: 24,
                      color: Color(0xFFFFFFFF),
                      strokeWidth: 2.8,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.icon,
    required this.on,
    required this.dark,
    this.onTap,
  });

  final String label;
  final String icon;
  final bool on;
  final bool dark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = dark
        ? const Color(0xFFFFFFFF)
        : (on ? AppColors.ink : AppColors.ink2);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: dark ? AppColors.ink : null,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgIcon(icon, size: 22, color: fg, strokeWidth: on ? 2.6 : 2),
            const SizedBox(height: 3),
            Text(
              label,
              style: ui(10.5, weight: FontWeight.w700, color: fg, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}
