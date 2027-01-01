import 'package:flutter/widgets.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/press_scale.dart';
import '../../../widgets/svg_icon.dart';
import '../../orders/format.dart';
import '../../orders/order.dart';

/// Header berwarna: "N barang dicari" dan progres.
class ShopHeader extends StatelessWidget {
  const ShopHeader({super.key, required this.total, required this.done});

  final int total;
  final int done;

  @override
  Widget build(BuildContext context) {
    final left = total - done;
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.main,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(16, top + 10, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'MODE BELANJA',
            style: ui(
              11,
              weight: FontWeight.w800,
              color: AppColors.onMainDim,
              letterSpacingEm: .1,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  left == 0 && total > 0
                      ? 'Semua beres'
                      : '$left barang dicari',
                  style: ui(
                    24,
                    weight: FontWeight.w800,
                    color: const Color(0xFFF5F1EA),
                    letterSpacingEm: -.02,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.zero,
                child: Text(
                  '$done/$total beres',
                  style: mono(13, color: AppColors.onMainDim),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Container(
              height: 6,
              color: const Color(0x40FFFFFF),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: total == 0 ? 0 : done / total,
                child: Container(color: AppColors.brand),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Dikelompokkan per brand. Barang yang belum transfer disembunyikan, bisa ditampilkan lewat toggle di bawah.',
            style: ui(12.5, color: AppColors.onMainDim),
          ),
        ],
      ),
    );
  }
}

/// Judul brand yang menempel di atas daftar: nama besar, jumlah yang masih
/// dicari, dan progres. Tanpa bayangan.
class BrandHeader extends StatelessWidget {
  const BrandHeader({
    super.key,
    required this.brand,
    required this.todo,
    required this.percent,
  });

  final String brand;
  final int todo;
  final int percent;

  /// Tinggi total (termasuk jarak atas dan bawah) untuk header yang menempel.
  static const extent = 72.0;

  @override
  Widget build(BuildContext context) {
    // Kepala menempel ke atas daftar barangnya: satu kelompok, tanpa jeda.
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: const BoxDecoration(
          color: AppColors.mainDeep,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.card),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    brand,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ui(
                      20,
                      weight: FontWeight.w800,
                      letterSpacingEm: -.01,
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    todo > 0 ? '$todo dicari' : 'beres semua',
                    style: ui(
                      14,
                      weight: FontWeight.w600,
                      color: AppColors.onMainDim,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 56,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$percent%',
                    style: mono(
                      13,
                      weight: FontWeight.w600,
                      color: const Color(0xFFFFFFFF),
                    ),
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: Container(
                      height: 6,
                      color: const Color(0x40FFFFFF),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: percent / 100,
                        child: Container(color: AppColors.brand),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pembungkus untuk header brand yang menempel (sliver persistent header).
class BrandHeaderDelegate extends SliverPersistentHeaderDelegate {
  BrandHeaderDelegate({
    required this.brand,
    required this.todo,
    required this.percent,
  });

  final String brand;
  final int todo;
  final int percent;

  @override
  double get minExtent => BrandHeader.extent;
  @override
  double get maxExtent => BrandHeader.extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => BrandHeader(brand: brand, todo: todo, percent: percent);

  @override
  bool shouldRebuild(BrandHeaderDelegate old) =>
      old.brand != brand || old.todo != todo || old.percent != percent;
}

/// Kartu barang di Mode belanja. Baris aksi selalu dua tombol sama lebar:
/// [aksi utama | Kosong] (atau [Selesai | Urungkan] kalau sudah beres).
class ShopCard extends StatelessWidget {
  const ShopCard({
    super.key,
    required this.order,
    required this.onAda,
    required this.onKosong,
    required this.onFillPrice,
    required this.onMarkPaid,
    required this.onBought,
    required this.onSendInfo,
    required this.onToggleHidden,
    required this.onRedo,
    this.last = true,
  });

  /// Barang terakhir di kelompok brand: menutup kartu dengan sudut bawah.
  final bool last;
  final Order order;
  final VoidCallback onAda;
  final VoidCallback onKosong;
  final VoidCallback onFillPrice;
  final VoidCallback onMarkPaid;
  final VoidCallback onBought;
  final VoidCallback onSendInfo;
  final VoidCallback onToggleHidden;
  final VoidCallback onRedo;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final finished =
        o.status == OrderStatus.dibeli || o.status == OrderStatus.kosong;
    final meta = [
      if (o.variant.isNotEmpty) o.variant,
      o.customer,
      if (o.fee > 0) 'fee ${rk(o.fee)}',
    ].join(' · ');
    return Opacity(
      opacity: finished ? .7 : 1,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: last
            ? BoxDecoration(
                color: AppColors.tag,
                border: Border.all(color: AppColors.line),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(AppRadius.card),
                ),
              )
            : const BoxDecoration(
                color: AppColors.tag,
                border: Border(
                  left: BorderSide(color: AppColors.line),
                  right: BorderSide(color: AppColors.line),
                  bottom: BorderSide(color: AppColors.rowLine),
                ),
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: AppColors.ink,
                      width: AppSize.line,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(o.size, style: AppText.sizeBadge),
                ),
                const SizedBox(width: AppSpace.x4),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      o.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.itemName.copyWith(
                        decoration: o.status == OrderStatus.kosong
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.x4),
                Text(
                  o.price > 0 ? rk(o.price) : 'Harga belum',
                  style: AppText.price,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.x2),
            Text(
              meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.meta,
            ),
            if (!finished) ...[
              const SizedBox(height: AppSpace.x3),
              _PayRow(order: o, onSendInfo: onSendInfo),
            ],
            const SizedBox(height: AppSpace.x4),
            _actions(o, finished),
          ],
        ),
      ),
    );
  }

  Widget _actions(Order o, bool finished) {
    if (finished) {
      final done = o.status == OrderStatus.dibeli;
      return Row(
        children: [
          Expanded(
            child: _Action(
              onTap: onToggleHidden,
              bg: done ? const Color(0xFFE2F4EC) : AppColors.warnBg,
              fg: done ? const Color(0xFF0A6B46) : AppColors.kosongInk,
              leading: _Tick(on: o.hidden),
              label: 'Selesai',
              semantics: 'Centang selesai',
            ),
          ),
          const SizedBox(width: AppSpace.x4),
          Expanded(
            child: _Action(
              onTap: onRedo,
              bg: AppColors.tag,
              fg: AppColors.ink,
              border: AppColors.line,
              label: 'Urungkan',
            ),
          ),
        ],
      );
    }
    final primary = switch (o.status) {
      _ when o.needsPrice => _Action(
        onTap: onFillPrice,
        bg: AppColors.main,
        fg: const Color(0xFFFFFFFF),
        label: 'Isi harga dulu',
      ),
      _ when !o.paid => _Action(
        onTap: onMarkPaid,
        bg: const Color(0xFFE0A800),
        fg: AppColors.kosongInk,
        label: 'Sudah transfer',
      ),
      OrderStatus.tersedia => _Action(
        onTap: onBought,
        bg: AppColors.beli,
        fg: const Color(0xFFFFFFFF),
        label: 'Sudah dibeli',
      ),
      _ => _Action(
        onTap: onAda,
        bg: AppColors.ada,
        fg: const Color(0xFFFFFFFF),
        label: 'Ada',
      ),
    };
    return Row(
      children: [
        Expanded(child: primary),
        const SizedBox(width: AppSpace.x4),
        Expanded(
          child: _Action(
            onTap: onKosong,
            bg: AppColors.warnBg,
            fg: AppColors.kosongInk,
            border: const Color(0xFFE0A800),
            label: 'Kosong',
          ),
        ),
      ],
    );
  }
}

/// Baris status pembayaran barang Ada: pil di kiri, ikon WA di kanan.
class _PayRow extends StatelessWidget {
  const _PayRow({required this.order, required this.onSendInfo});
  final Order order;
  final VoidCallback onSendInfo;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final stage = o.payStage;
    final (label, bg, fg) = o.needsPrice && stage != PayStage.paid
        ? ('Harga belum diisi', AppColors.chip, AppColors.label)
        : switch (stage) {
            PayStage.paid => (
              'Sudah transfer',
              const Color(0xFFE2F4EC),
              const Color(0xFF0A6B46),
            ),
            PayStage.waiting => (
              'Menunggu transfer',
              AppColors.warnBg,
              const Color(0xFF7A5600),
            ),
            PayStage.none => (
              'Belum transfer',
              AppColors.chip,
              AppColors.label,
            ),
          };
    final canSend =
        o.status == OrderStatus.tersedia &&
        stage != PayStage.paid &&
        !o.needsPrice;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: ui(11.5, weight: FontWeight.w800, color: fg),
              ),
            ],
          ),
        ),
        if (canSend)
          PressScale(
            onTap: onSendInfo,
            semanticLabel: 'Kirim info ke WhatsApp',
            child: SizedBox(
              width: 48,
              height: 40,
              child: Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 44,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F5E1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const SvgIcon(
                        Icons24.chat,
                        size: 22,
                        color: Color(0xFF0F5A2F),
                      ),
                    ),
                    if (o.infoSentAt != null)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: AppColors.beli,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.tag, width: 2),
                          ),
                          child: const SvgIcon(
                            Icons24.check,
                            size: 10,
                            color: Color(0xFFFFFFFF),
                            weight: IconWeight.strong,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.tag,
      border: Border.all(color: const Color(0xFF3A3731), width: 2),
      borderRadius: BorderRadius.circular(7),
    ),
    child: on
        ? const SvgIcon(
            Icons24.check,
            size: 14,
            color: AppColors.ink,
            weight: IconWeight.strong,
          )
        : null,
  );
}

class _Action extends StatelessWidget {
  const _Action({
    required this.onTap,
    required this.bg,
    required this.fg,
    required this.label,
    this.border,
    this.leading,
    this.semantics,
  });

  final VoidCallback onTap;
  final Color bg;
  final Color fg;
  final String label;
  final Color? border;
  final Widget? leading;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      semanticLabel: semantics,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          border: border == null
              ? null
              : Border.all(color: border!, width: AppSize.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 10)],
            Text(
              label,
              style: ui(14, weight: FontWeight.w800, color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sakelar "Tampilkan belum transfer" di bawah daftar belanja.
class UnpaidToggle extends StatelessWidget {
  const UnpaidToggle({
    super.key,
    required this.count,
    required this.on,
    required this.onTap,
  });
  final int count;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: on,
    child: PressScale(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.tag,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Tampilkan belum transfer ($count)',
                    style: ui(14, weight: FontWeight.w700),
                  ),
                  Text(
                    'Barang yang uangnya belum masuk disembunyikan',
                    style: ui(12, color: AppColors.ink2),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AnimatedContainer(
              duration: AppMotion.press,
              width: 46,
              height: 28,
              padding: const EdgeInsets.all(3),
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: on ? AppColors.beli : AppColors.ink3,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFFFFF),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
