import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/dashed_border.dart';
import '../../../widgets/press_scale.dart';
import '../../../widgets/svg_icon.dart';
import '../format.dart';
import '../order.dart';

/// Mengubah ketikan angka jadi berpisah ribuan: 589000 → "589.000".
class ThousandsFormatter extends TextInputFormatter {
  const ThousandsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue next,
  ) {
    final digits = next.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final text = groupThousands(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

int parseMoney(String s) => int.tryParse(s.replaceAll(RegExp(r'\D'), '')) ?? 0;

/// Isi sheet "Isi harga dulu": harga dan fee wajib terisi sebelum Dibeli.
class PriceSheet extends StatefulWidget {
  const PriceSheet({
    super.key,
    required this.order,
    required this.onConfirm,
    required this.onCancel,
    this.confirmLabel = 'Tandai Dibeli',
    this.blurb = 'Harga dan fee wajib terisi sebelum barang ditandai Dibeli.',
  });

  final Order order;

  /// Dipanggil dengan harga dan fee yang valid (keduanya > 0).
  final void Function(int price, int fee) onConfirm;
  final VoidCallback onCancel;

  /// Teks tombol utama (Mode belanja memakai "Simpan harga").
  final String confirmLabel;
  final String blurb;

  @override
  State<PriceSheet> createState() => _PriceSheetState();
}

class _PriceSheetState extends State<PriceSheet> {
  late final _price = TextEditingController(
    text: widget.order.price > 0 ? groupThousands(widget.order.price) : '',
  );
  late final _fee = TextEditingController(
    text: widget.order.fee > 0 ? groupThousands(widget.order.fee) : '',
  );
  bool _tried = false;
  static const _chips = [15, 20, 30, 40];

  @override
  void dispose() {
    _price.dispose();
    _fee.dispose();
    super.dispose();
  }

  void _submit() {
    final p = parseMoney(_price.text), f = parseMoney(_fee.text);
    if (p <= 0 || f <= 0) {
      setState(() => _tried = true);
      return;
    }
    widget.onConfirm(p, f);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final p = parseMoney(_price.text), f = parseMoney(_fee.text);
    final sub = [
      if (o.variant.isNotEmpty) o.variant,
      o.size,
      o.customer,
    ].join(' · ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Isi harga dulu', style: AppText.sheetTitle),
        const SizedBox(height: AppSpace.x2),
        Text(
          widget.blurb,
          style: ui(13.5, color: AppColors.label, height: 19 / 13.5),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.tag,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(AppRadius.box),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                o.brand.toUpperCase(),
                style: ui(
                  11,
                  weight: FontWeight.w800,
                  color: AppColors.ink2,
                  letterSpacingEm: .08,
                ),
              ),
              const SizedBox(height: 2),
              Text(o.name, style: ui(15, weight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(sub, style: ui(12.5, color: AppColors.ink2)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: MoneyField(
                label: 'Harga barang',
                controller: _price,
                error: _tried && p <= 0 ? 'Isi harganya dulu' : null,
                onChanged: () => setState(() {}),
              ),
            ),
            const SizedBox(width: AppSpace.x5),
            Expanded(
              child: MoneyField(
                label: 'Fee jastip',
                controller: _fee,
                error: _tried && f <= 0 ? 'Isi fee-nya dulu' : null,
                onChanged: () => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (var i = 0; i < _chips.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpace.x3),
              Expanded(
                child: PressScale(
                  onTap: () => setState(
                    () => _fee.text = groupThousands(_chips[i] * 1000),
                  ),
                  child: Container(
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: f == _chips[i] * 1000
                          ? AppColors.tag
                          : AppColors.chip,
                      border: Border.all(
                        color: f == _chips[i] * 1000
                            ? AppColors.ink
                            : AppColors.chip,
                        width: AppSize.line,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Text(
                      '${_chips[i]}rb',
                      style: mono(13, weight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        DashedBorder(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 15.33,
              vertical: 13.33,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tagihan ke pelanggan',
                  style: ui(13.5, weight: FontWeight.w700),
                ),
                Text(rp(p + f), style: mono(19, weight: FontWeight.w600)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              flex: 1387,
              child: PressScale(
                onTap: widget.onCancel,
                child: Container(
                  height: AppSize.buttonPrimary,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.tag,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  child: Text(
                    'Nanti dulu',
                    style: ui(15, weight: FontWeight.w800),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.x4),
            Expanded(
              flex: 2033,
              child: PressScale(
                onTap: _submit,
                child: Container(
                  height: AppSize.buttonPrimary,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.beli,
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SvgIcon(
                        Icons24.check,
                        size: 18,
                        color: Color(0xFFFFFFFF),
                        weight: IconWeight.strong,
                      ),
                      const SizedBox(width: AppSpace.x4),
                      Text(
                        widget.confirmLabel,
                        style: ui(
                          15,
                          weight: FontWeight.w800,
                          color: const Color(0xFFFFFFFF),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    this.error,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            children: const [
              TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.danger),
              ),
            ],
          ),
          style: AppText.fieldLabel,
        ),
        const SizedBox(height: 5),
        Container(
          height: AppSize.inputLarge,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.tag,
            border: Border.all(
              color: error != null ? AppColors.danger : AppColors.line,
              width: error != null ? 2 : AppSize.line,
            ),
            borderRadius: BorderRadius.circular(AppRadius.input),
          ),
          child: Row(
            children: [
              Text('Rp', style: mono(13, color: AppColors.ink2)),
              const SizedBox(width: AppSpace.x4),
              Expanded(
                child: Semantics(
                  label: label,
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [ThousandsFormatter()],
                    onChanged: (_) => onChanged(),
                    style: mono(16),
                    cursorColor: AppColors.ink,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.only(left: 2),
                      hintText: '0',
                      hintStyle: mono(16, color: AppColors.hint),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 5),
          Text(
            error!,
            style: ui(12, weight: FontWeight.w700, color: AppColors.danger),
          ),
        ],
      ],
    );
  }
}
