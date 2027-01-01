import 'package:material_ui/material_ui.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/press_scale.dart';
import '../../../widgets/svg_icon.dart';
import '../../orders/format.dart';
import '../../orders/order.dart';
import '../../orders/widgets/price_sheet.dart';

/// Lembar biaya event: daftar biaya (ketuk X untuk hapus), chip tambah cepat,
/// dan form untuk biaya atau jumlah lain ("Biaya lain").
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

  /// Biaya yang sering dipakai, sekali ketuk langsung tercatat.
  static const quick = [
    ('Tiket masuk', 25000),
    ('Transport', 50000),
    ('Parkir', 10000),
    ('Makan', 40000),
    ('Ongkir', 30000),
  ];

  @override
  State<CostSheet> createState() => _CostSheetState();
}

class _CostSheetState extends State<CostSheet> {
  final _label = TextEditingController();
  final _amount = TextEditingController();
  bool _tried = false;
  bool _custom = false;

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
      _custom = false;
    });
  }

  Widget _chip(String label, VoidCallback onTap) => PressScale(
    onTap: onTap,
    child: Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 11.67),
      decoration: BoxDecoration(
        color: AppColors.tag,
        border: Border.all(color: AppColors.line, width: AppSize.line),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(label, style: ui(13, weight: FontWeight.w700)),
      ),
    ),
  );

  Widget _row(EventCost c) => Container(
    constraints: const BoxConstraints(minHeight: 47),
    padding: const EdgeInsets.fromLTRB(14, 0, 6, 0),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.rowLine)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(c.label, style: ui(14, weight: FontWeight.w600)),
        ),
        const SizedBox(width: 10),
        Text(
          c.amount % 1000 == 0 ? rk(c.amount) : rp(c.amount),
          style: mono(14, weight: FontWeight.w600),
        ),
        const SizedBox(width: 10),
        PressScale(
          onTap: () => widget.onDelete(c),
          semanticLabel: 'Hapus ${c.label}',
          child: const SizedBox(
            width: 36,
            height: 46,
            child: Center(
              child: SvgIcon(
                Icons24.close,
                size: 14,
                color: AppColors.ink2,
                weight: IconWeight.strong,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final maxList = MediaQuery.sizeOf(context).height * .35;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Biaya event', style: AppText.sheetTitle),
        const SizedBox(height: 12),
        if (widget.costs.isEmpty)
          Text('Belum ada biaya.', style: AppText.bodySecondary)
        else
          Container(
            constraints: BoxConstraints(maxHeight: maxList),
            clipBehavior: Clip.antiAlias,
            padding: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              color: AppColors.tag,
              borderRadius: BorderRadius.circular(AppRadius.box),
            ),
            foregroundDecoration: BoxDecoration(
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(AppRadius.box),
            ),
            child: SingleChildScrollView(
              child: Column(children: [for (final c in widget.costs) _row(c)]),
            ),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Text('Tambah cepat', style: AppText.fieldLabel)),
            PressScale(
              onTap: () => setState(() => _custom = !_custom),
              child: Text(
                _custom ? 'Batal' : 'Biaya lain',
                style: ui(
                  12,
                  weight: FontWeight.w800,
                ).copyWith(decoration: TextDecoration.underline),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (label, amount) in CostSheet.quick)
              _chip(
                '+ $label ${rk(amount)}',
                () => widget.onAdd(label, amount),
              ),
          ],
        ),
        if (_custom) ...[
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
                  error: _tried && _label.text.trim().isEmpty
                      ? 'Isi dulu'
                      : null,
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
        ],
        const SizedBox(height: 12),
        PressScale(
          onTap: _custom ? _add : widget.onClose,
          child: Container(
            height: AppSize.buttonSecondary,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.main,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Text(
              _custom ? 'Tambah biaya' : 'Selesai',
              style: ui(
                15,
                weight: FontWeight.w800,
                color: const Color(0xFFFFFFFF),
              ),
            ),
          ),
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
          height: AppSize.input,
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
