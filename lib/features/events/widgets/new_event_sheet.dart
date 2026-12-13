import 'package:material_ui/material_ui.dart';

import '../../../theme/tokens.dart';
import '../../../theme/typography.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/press_scale.dart';

const _mon = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _fmt(DateTime d) => '${d.day} ${_mon[d.month - 1]} ${d.year}';

/// Isi sheet "Bazaar baru": nama (wajib), penyelenggara, mulai dan selesai.
class NewEventSheet extends StatefulWidget {
  const NewEventSheet({super.key, required this.today, required this.onSave});

  final DateTime today;
  final void Function(
    String name,
    String organizer,
    DateTime start,
    DateTime end,
  )
  onSave;

  @override
  State<NewEventSheet> createState() => _NewEventSheetState();
}

class _NewEventSheetState extends State<NewEventSheet> {
  final _name = TextEditingController();
  final _org = TextEditingController();
  late DateTime _start = DateTime(
    widget.today.year,
    widget.today.month,
    widget.today.day,
  );
  late DateTime _end = _start;
  bool _tried = false;

  @override
  void dispose() {
    _name.dispose();
    _org.dispose();
    super.dispose();
  }

  Future<void> _pick(bool isStart) async {
    final initial = isStart ? _start : _end;
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(widget.today.year - 1),
      lastDate: DateTime(widget.today.year + 3),
    );
    if (d == null) return;
    setState(() {
      if (isStart) {
        _start = d;
        if (_end.isBefore(d)) _end = d;
      } else {
        _end = d.isBefore(_start) ? _start : d;
      }
    });
  }

  void _save() {
    if (_name.text.trim().isEmpty) {
      setState(() => _tried = true);
      return;
    }
    widget.onSave(_name.text.trim(), _org.text.trim(), _start, _end);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Bazaar baru', style: AppText.sheetTitle),
        const SizedBox(height: AppSpace.x6),
        AppTextField(
          label: 'Nama bazaar',
          required: true,
          controller: _name,
          hint: 'Contoh: Hijab Fest Jakarta',
          error: _tried && _name.text.trim().isEmpty
              ? 'Isi nama bazaarnya dulu'
              : null,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpace.x6),
        AppTextField(
          label: 'Penyelenggara',
          controller: _org,
          hint: 'Contoh: Muslimah Fair',
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: AppSpace.x6),
        Row(
          children: [
            Expanded(
              child: _DateField(
                label: 'Mulai',
                value: _fmt(_start),
                onTap: () => _pick(true),
              ),
            ),
            const SizedBox(width: AppSpace.x5),
            Expanded(
              child: _DateField(
                label: 'Selesai',
                value: _fmt(_end),
                onTap: () => _pick(false),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.x6),
        PressScale(
          onTap: _save,
          child: Container(
            height: AppSize.buttonPrimary,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Text(
              'Simpan bazaar',
              style: ui(
                16,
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

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.fieldLabel),
        const SizedBox(height: 5),
        PressScale(
          onTap: onTap,
          semanticLabel: '$label: $value',
          child: Container(
            height: AppSize.input,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: AppColors.tag,
              border: Border.all(color: AppColors.line, width: 1.5),
              borderRadius: BorderRadius.circular(AppRadius.input),
            ),
            child: Text(value, style: mono(14)),
          ),
        ),
      ],
    );
  }
}
