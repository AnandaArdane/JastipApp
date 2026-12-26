import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/press_scale.dart';
import '../../orders/format.dart';
import '../today_data.dart';

const _onDark = Color(0xFFBDB5A8);
const _mint = Color(0xFF7FE0A8);
const _gold = Color(0xFFF4C95D);
const _coral = Color(0xFFF08A7A);

/// Isi tab "Hari ini" di Laporan: empat kartu untuk keputusan saat bazaar.
class TodayView extends StatelessWidget {
  const TodayView({
    super.key,
    required this.report,
    required this.onShop,
    required this.onOrders,
  });
  final TodayReport report;
  final VoidCallback onShop;
  final VoidCallback onOrders;

  @override
  Widget build(BuildContext context) {
    final r = report;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading(1, 'Uang titipan yang kamu pegang'),
        _Held(r),
        const _Heading(2, 'Siap dibeli'),
        _Ready(r, onShop),
        const _Heading(3, 'Belum transfer'),
        _Unpaid(r, onOrders),
        const _Heading(4, 'Berhasil dibeli'),
        _Success(r),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.n, this.text);
  final int n;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
    child: Row(
      children: [
        Container(
          width: 18,
          height: 18,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.brand,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$n',
            style: ui(
              11,
              weight: FontWeight.w700,
              color: const Color(0xFFFFFFFF),
              height: 1,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text.toUpperCase(),
          style: ui(
            11,
            weight: FontWeight.w700,
            color: AppColors.ink2,
            letterSpacingEm: .08,
          ),
        ),
      ],
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.dark = false});
  final Widget child;
  final bool dark;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: dark ? AppColors.ink : AppColors.tag,
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: dark ? null : Border.all(color: AppColors.line),
    ),
    child: child,
  );
}

class _LegendRow extends StatelessWidget {
  const _LegendRow(this.color, this.label, this.value, {this.textColor});
  final Color color;
  final String label;
  final String value;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final c = textColor ?? AppColors.ink;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: ui(13, color: c)),
          ),
          Text(value, style: mono(13, color: c)),
        ],
      ),
    );
  }
}

class _Held extends StatelessWidget {
  const _Held(this.r);
  final TodayReport r;

  @override
  Widget build(BuildContext context) {
    const light = Color(0xFFE8E2D6);
    final empty = r.held == 0;
    return _Card(
      dark: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            empty
                ? 'Belum ada uang masuk'
                : 'Uang pelanggan, belum jadi untungmu',
            style: ui(13, color: _onDark),
          ),
          const SizedBox(height: 2),
          Text(
            rp(r.held),
            style: mono(32, weight: FontWeight.w600, color: _mint),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 10,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (empty)
                    const Expanded(child: ColoredBox(color: Color(0xFF4A453E)))
                  else ...[
                    if (r.readySpend > 0)
                      Expanded(
                        flex: r.readySpend,
                        child: const ColoredBox(color: _mint),
                      ),
                    if (r.heldFee > 0) ...[
                      if (r.readySpend > 0) const SizedBox(width: 2),
                      Expanded(
                        flex: r.heldFee,
                        child: const ColoredBox(color: _gold),
                      ),
                    ],
                    if (r.refund > 0) ...[
                      if (r.readySpend + r.heldFee > 0)
                        const SizedBox(width: 2),
                      Expanded(
                        flex: r.refund,
                        child: const ColoredBox(color: _coral),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 2),
          _LegendRow(
            _mint,
            'Untuk beli barang (${r.readyCount} barang)',
            rp(r.readySpend),
            textColor: light,
          ),
          _LegendRow(
            _gold,
            'Fee, jadi milikmu setelah dibeli',
            rp(r.heldFee),
            textColor: light,
          ),
          _LegendRow(
            _coral,
            'Harus dikembalikan (${r.refundCount} refund)',
            rp(r.refund),
            textColor: light,
          ),
          const SizedBox(height: 8),
          Text(
            'Jangan dicampur dengan uang pribadi. Turun saat kamu belanja atau refund.',
            style: ui(12, color: _onDark),
          ),
        ],
      ),
    );
  }
}

class _CardTop extends StatelessWidget {
  const _CardTop(this.title, this.sub, this.value);
  final String title;
  final String sub;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: ui(14, weight: FontWeight.w700)),
            Text(sub, style: ui(12, color: AppColors.ink2)),
          ],
        ),
      ),
      Text(value, style: mono(20, weight: FontWeight.w600)),
    ],
  );
}

class _Line extends StatelessWidget {
  const _Line({
    required this.title,
    required this.sub,
    required this.value,
    this.tag,
    this.tagWarn = false,
    this.first = false,
    this.subColor,
  });
  final String title;
  final String sub;
  final String value;
  final String? tag;
  final bool tagWarn;
  final bool first;
  final Color? subColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 9),
    decoration: BoxDecoration(
      border: first
          ? null
          : const Border(top: BorderSide(color: AppColors.rowLine)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: ui(14, weight: FontWeight.w600)),
              Text(sub, style: ui(12, color: subColor ?? AppColors.ink2)),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(value, style: mono(14)),
            if (tag != null)
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: tagWarn ? AppColors.warnBg : AppColors.chip,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  tag!,
                  style: ui(
                    11,
                    weight: FontWeight.w600,
                    color: tagWarn ? AppColors.warnInk : AppColors.ink2,
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class _Btn extends StatelessWidget {
  const _Btn(this.label, this.onTap, {this.dark = true});
  final String label;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: PressScale(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: dark ? AppColors.ink : AppColors.chip,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: ui(
            14,
            weight: FontWeight.w700,
            color: dark ? const Color(0xFFFFFFFF) : AppColors.ink,
          ),
        ),
      ),
    ),
  );
}

class _Ready extends StatelessWidget {
  const _Ready(this.r, this.onShop);
  final TodayReport r;
  final VoidCallback onShop;

  @override
  Widget build(BuildContext context) {
    if (r.readyCount == 0) {
      return _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _CardTop('0 barang', 'belum ada yang sudah transfer', 'Rp0'),
            Text(
              'Barang muncul di sini setelah pelanggannya transfer.',
              style: ui(12, color: AppColors.ink2),
            ),
          ],
        ),
      );
    }
    return _Card(
      child: Column(
        children: [
          _CardTop(
            '${r.readyCount} barang',
            'sudah transfer, tinggal belanja',
            rp(r.readySpend),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < r.readyBrands.length; i++)
            _Line(
              first: i == 0,
              title: r.readyBrands[i].brand,
              sub:
                  '${r.readyBrands[i].count} barang · fee ${rp(r.readyBrands[i].fee)}',
              value: rp(r.readyBrands[i].spend),
            ),
          _Btn('Mulai belanja', onShop),
        ],
      ),
    );
  }
}

class _Unpaid extends StatelessWidget {
  const _Unpaid(this.r, this.onOrders);
  final TodayReport r;
  final VoidCallback onOrders;

  @override
  Widget build(BuildContext context) {
    final list = r.unpaidCustomers;
    if (list.isEmpty) {
      return _Card(
        child: Text(
          'Semua pelanggan sudah transfer.',
          style: ui(13, color: AppColors.ink2),
        ),
      );
    }
    return _Card(
      child: Column(
        children: [
          _CardTop(
            '${list.length} pelanggan',
            '${r.unpaidItems} barang belum dibayar',
            rp(r.unpaidTotal),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < list.length; i++)
            _Line(
              first: i == 0,
              title: list[i].name,
              sub: list[i].noPrice == 0
                  ? '${list[i].count} barang'
                  : '${list[i].count} barang · ${list[i].noPrice} belum ada harga',
              subColor: list[i].noPrice == 0 ? null : AppColors.warnInk,
              value: rp(list[i].total),
              tag: list[i].billed && list[i].total > 0
                  ? 'Menunggu transfer'
                  : 'Belum ditagih',
              tagWarn: list[i].billed && list[i].total > 0,
            ),
          _Btn('Lihat di Titipan', onOrders, dark: false),
        ],
      ),
    );
  }
}

class _Success extends StatelessWidget {
  const _Success(this.r);
  final TodayReport r;

  @override
  Widget build(BuildContext context) {
    final p = r.successPercent;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 92,
                height: 92,
                child: CustomPaint(
                  painter: _RingPainter(p == null ? 0 : r.bought / r.decided),
                  child: Center(
                    child: Text(
                      p == null ? '-' : '$p%',
                      style: ui(17, weight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  children: [
                    _LegendRow(AppColors.beli, 'Dibeli', '${r.bought}'),
                    _LegendRow(
                      const Color(0xFF9A9184),
                      'Kosong',
                      '${r.kosong}',
                    ),
                    _LegendRow(const Color(0xFFD6CFC2), 'Batal', '${r.batal}'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.rowLine)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Fee yang hilang karena kosong atau batal',
                    style: ui(12, color: AppColors.ink2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  rp(r.lostFee),
                  style: mono(
                    14,
                    weight: FontWeight.w600,
                    color: AppColors.brand,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            r.decided == 0
                ? '${r.running} barang masih berjalan.'
                : 'Dari ${r.decided} barang yang sudah diputuskan. ${r.running} lagi masih berjalan.',
            style: ui(12, color: AppColors.ink2),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction);
  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 92 * 5 / 36;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.width - w) / 2,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = AppColors.chip;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    if (fraction > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * fraction,
        false,
        base..color = AppColors.beli,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction;
}
