import 'package:material_ui/material_ui.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/press_scale.dart';
import '../../../widgets/svg_icon.dart';
import '../../orders/format.dart';
import '../../orders/order.dart';
import '../../orders/widgets/price_sheet.dart';

/// Lembar biaya event: daftar biaya (ketuk X untuk hapus) dan form tambah.
class CostSheet extends StatefulWidget {
  const CostSheet({
    super.key,
    required this.costs,
    required this.onAdd,
    required this.onDelete,
    required this.onClose,
  });

  final List<EventCost> costs;
  final void Function(String label, int amount) onAdd;
  final ValueChanged<EventCost> onDelete;
  final VoidCallback onClose;

  static const labels = [
    'Tiket',
    'Transport',
    'Parkir',
    'Makan',
    'Packing',
    'Ongkir',
  ];

  @override
  State<CostSheet> createState() => _CostSheetState();
}

class _CostSheetState extends State<CostSheet> {
  final _label = TextEditingController();
  final _amount = TextEditingController();
  bool _tried = false;

  @override
  void dispose() {
    _label.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _add() {
    final a = parseMoney(_amount.text);
    if (_label.text.trim().isEmpty || a <= 0) {
      setState(() => _tried = true);
      return;
    }
    widget.onAdd(_label.text.trim(), a);
    setState(() {
      _label.clear();
      _amount.clear();
      _tried = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.costs.fold<int>(0, (s, c) => s + c.amount);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Biaya event', style: AppText.sheetTitle)),
            Text(rp(total), style: mono(16, weight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 10),
        if (widget.costs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('Belum ada biaya.', style: AppText.bodySecondary),
          )
        else
          for (final c in widget.costs)
            Container(
              height: 48,
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.rowLine)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      c.label,
                      style: ui(15, weight: FontWeight.w700),
                    ),
                  ),
                  Text(rp(c.amount), style: mono(14.5)),
                  PressScale(
                    onTap: () => widget.onDelete(c),
                    semanticLabel: 'Hapus ${c.label}',
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: SvgIcon(
                          Icons24.close,
                          size: 18,
                          color: AppColors.ink2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final l in CostSheet.labels)
              PressScale(
                onTap: () => setState(() => _label.text = l),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: _label.text == l ? AppColors.ink : AppColors.chip,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      l,
                      style: ui(
                        13,
                        weight: FontWeight.w700,
                        color: _label.text == l
                            ? const Color(0xFFFFFFFF)
                            : AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 11,
              child: AppTextField(
                label: 'Nama biaya',
                controller: _label,
                hint: 'Tiket, parkir, ...',
                error: _tried && _label.text.trim().isEmpty ? 'Isi dulu' : null,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: AppSpace.x4),
            Expanded(
              flex: 10,
              child: _AmountField(
                controller: _amount,
                error: _tried && parseMoney(_amount.text) <= 0
                    ? 'Isi dulu'
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              flex: 10,
              child: PressScale(
                onTap: widget.onClose,
                child: Container(
                  height: AppSize.buttonPrimary,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.tag,
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  child: Text('Tutup', style: ui(15, weight: FontWeight.w800)),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.x4),
            Expanded(
              flex: 14,
              child: PressScale(
                onTap: _add,
                child: Container(
                  height: AppSize.buttonPrimary,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  child: Text(
                    'Tambah biaya',
                    style: ui(
                      15,
                      weight: FontWeight.w800,
                      color: const Color(0xFFFFFFFF),
                    ),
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

class _AmountField extends StatelessWidget {
  const _AmountField({required this.controller, this.error});
  final TextEditingController controller;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Jumlah', style: AppText.fieldLabel),
        const SizedBox(height: 5),
        Container(
          height: AppSize.inputLarge,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.tag,
            border: Border.all(
              color: error != null ? AppColors.danger : AppColors.line,
              width: error != null ? 2 : 1.5,
            ),
            borderRadius: BorderRadius.circular(AppRadius.input),
          ),
          child: Row(
            children: [
              Text('Rp', style: mono(13, color: AppColors.ink2)),
              const SizedBox(width: AppSpace.x4),
              Expanded(
                child: Semantics(
                  label: 'Jumlah biaya',
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [ThousandsFormatter()],
                    style: mono(15),
                    cursorColor: AppColors.ink,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintText: '0',
                      hintStyle: mono(15, color: AppColors.ink3),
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
