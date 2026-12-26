import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'press_scale.dart';
import 'svg_icon.dart';

enum MainTab { orders, shop, report }

/// Bar bawah: tiga tab (Titipan, Belanja, Laporan) dan tombol + oranye.
class MainTabBar extends StatelessWidget {
  const MainTabBar({super.key, required this.current, this.onTab, this.onAdd});

  final MainTab current;
  final ValueChanged<MainTab>? onTab;
  final VoidCallback? onAdd;

  static const _tabs = [
    (MainTab.orders, 'Titipan', Icons24.tabOrders),
    (MainTab.shop, 'Belanja', Icons24.tabShop),
    (MainTab.report, 'Laporan', Icons24.tabReport),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottom > 0 ? bottom + 4 : 26),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          for (final (tab, label, icon) in _tabs) ...[
            Expanded(
              child: PressScale(
                onTap: onTab == null ? null : () => onTab!(tab),
                child: _Tab(
                  label: label,
                  icon: icon,
                  on: tab == current,
                  // Di mockup hanya tab Belanja yang aktif berupa pil gelap.
                  pill: tab == MainTab.shop,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.x3),
          ],
          PressScale(
            onTap: onAdd,
            semanticLabel: 'Tambah titipan',
            child: Container(
              width: AppSize.addWidth,
              height: AppSize.add,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.brand,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: const SvgIcon(
                Icons24.add,
                size: 24,
                color: Color(0xFFFFFFFF),
                weight: IconWeight.strong,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.icon,
    required this.on,
    this.pill = false,
  });

  final String label;
  final String icon;
  final bool on;
  final bool pill;

  @override
  Widget build(BuildContext context) {
    final fg = on
        ? (pill ? const Color(0xFFFFFFFF) : AppColors.ink)
        : AppColors.ink2;
    return Container(
      height: AppSize.tab,
      decoration: BoxDecoration(
        color: on && pill ? AppColors.ink : null,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgIcon(
            icon,
            size: 22,
            color: fg,
            weight: on ? IconWeight.strong : IconWeight.regular,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: ui(
              11,
              weight: on ? FontWeight.w800 : FontWeight.w700,
              color: fg,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
