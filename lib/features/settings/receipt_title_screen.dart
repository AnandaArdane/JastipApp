import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/jastip_repository.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/screen_header.dart';
import '../orders/order.dart';
import '../payment/message_lines.dart';
import '../payment/payment_message.dart';
import 'settings_screen.dart';

const _sample = Order(
  id: 'contoh',
  eventId: '',
  brand: 'Huwaida Atelier',
  size: 'M',
  name: 'Abaya Daily Basic',
  variant: 'Hitam',
  customer: '',
  wa: '',
  price: 450000,
  fee: 40000,
);

/// Ubah judul di baris atas pesan tagihan, dengan contoh pesan yang ikut
/// berubah. Ditutup dengan `true` kalau disimpan.
class ReceiptTitleScreen extends StatefulWidget {
  const ReceiptTitleScreen({
    super.key,
    required this.repository,
    this.now = DateTime.now,
  });

  final JastipRepository repository;
  final DateTime Function() now;

  @override
  State<ReceiptTitleScreen> createState() => _ReceiptTitleScreenState();
}

class _ReceiptTitleScreenState extends State<ReceiptTitleScreen> {
  late final _title = TextEditingController(
    text: widget.repository.receiptTitle,
  );
  ReceiptStyle _style = ReceiptStyle.struk;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await widget.repository.saveReceiptTitle(_title.text);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final message = buildReceiptMessage(
      orders: const [_sample],
      date: widget.now(),
      title: _title.text,
      style: _style,
      eventName: 'Bazaar Raya Collections',
    );
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, pad.top + 10, 16, 16),
              children: [
                const ScreenHeader(
                  title: 'Judul struk',
                  subtitle: 'Baris paling atas di pesan tagihan',
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Judul',
                  controller: _title,
                  hint: 'Contoh: Jastip Nan',
                  counter: '${_title.text.length}/$receiptTitleMax',
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(receiptTitleMax),
                  ],
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ditulis dengan huruf besar. Kosongkan kalau tidak mau ada judul.',
                        style: ui(12.5, color: AppColors.ink2, height: 1.45),
                      ),
                    ),
                    const SizedBox(width: 12),
                    PressScale(
                      onTap: () =>
                          setState(() => _title.text = defaultReceiptTitle),
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        child: Text(
                          'Pakai bawaan',
                          style: ui(
                            12.5,
                            weight: FontWeight.w800,
                          ).copyWith(decoration: TextDecoration.underline),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const SettingsSection('Contoh pesan'),
                const SizedBox(height: 10),
                Row(
                  spacing: 6,
                  children: [
                    for (final s in ReceiptStyle.values)
                      Expanded(
                        child: _StyleButton(
                          label: s.label,
                          on: s == _style,
                          onTap: () => setState(() => _style = s),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                _Preview(message, style: _style),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              pad.bottom > 0 ? pad.bottom + 4 : 28,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: PressScale(
              onTap: _save,
              child: Container(
                height: AppSize.buttonPrimary,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.main,
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
                child: Text(
                  'Simpan',
                  style: ui(
                    16,
                    weight: FontWeight.w800,
                    color: const Color(0xFFFFFFFF),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StyleButton extends StatelessWidget {
  const _StyleButton({
    required this.label,
    required this.on,
    required this.onTap,
  });
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: onTap,
    child: Container(
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: on ? AppColors.main : AppColors.tag,
        border: Border.all(color: on ? AppColors.main : AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Text(
        label,
        style: ui(
          13,
          weight: FontWeight.w700,
          color: on ? const Color(0xFFFFFFFF) : AppColors.label,
        ),
      ),
    ),
  );
}

/// Pesan seperti yang terlihat di WhatsApp: struk di kotak putih, atau teks
/// dengan `*tebal*` dan `_miring_` yang sudah jadi.
class _Preview extends StatelessWidget {
  const _Preview(this.message, {required this.style});
  final String message;
  final ReceiptStyle style;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    alignment: Alignment.centerLeft,
    decoration: const BoxDecoration(
      color: AppColors.waBg,
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(14),
        topRight: Radius.circular(14),
        bottomRight: Radius.circular(14),
        bottomLeft: Radius.circular(4),
      ),
    ),
    child: style == ReceiptStyle.fleksibel
        ? FormattedLines(message)
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.tag,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ReceiptLines(message.replaceAll('```', '')),
            ),
          ),
  );
}
