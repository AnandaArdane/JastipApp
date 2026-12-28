import 'package:material_ui/material_ui.dart';

import 'package:flutter/services.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart' as t;
import '../theme/typography.dart' show AppText, ui;

/// Kolom isian bergaya papan opsi A: label kecil di atas, kotak 46 tinggi
/// dengan border 1,5 (merah kalau [error]).
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.required = false,
    this.error,
    this.keyboardType,
    this.mono = false,
    this.onChanged,
    this.textCapitalization = TextCapitalization.sentences,
    this.counter,
    this.inputFormatters,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool required;
  final String? error;
  final TextInputType? keyboardType;
  final bool mono;
  final ValueChanged<String>? onChanged;
  final TextCapitalization textCapitalization;

  /// Teks kecil di ujung kanan label, misalnya "13/32".
  final String? counter;
  final List<TextInputFormatter>? inputFormatters;

  /// Lebih dari 1 = kolom beberapa baris yang tumbuh ke bawah.
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final style = mono ? t.mono(15) : ui(15);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: label,
                  children: [
                    if (required)
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(color: AppColors.danger),
                      ),
                  ],
                ),
                style: AppText.fieldLabel,
              ),
            ),
            if (counter != null)
              Text(
                counter!,
                style: t.mono(
                  12,
                  weight: FontWeight.w500,
                  color: AppColors.label,
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        Container(
          height: maxLines > 1 ? null : AppSize.input,
          constraints: maxLines > 1
              ? const BoxConstraints(minHeight: AppSize.input)
              : null,
          padding: EdgeInsets.symmetric(
            horizontal: 13,
            vertical: maxLines > 1 ? 12 : 0,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.tag,
            border: Border.all(
              color: error != null ? AppColors.danger : AppColors.line,
              width: AppSize.line,
            ),
            borderRadius: BorderRadius.circular(AppRadius.input),
          ),
          child: TextField(
            controller: controller,
            keyboardType: maxLines > 1
                ? TextInputType.multiline
                : keyboardType,
            minLines: 1,
            maxLines: maxLines,
            textCapitalization: textCapitalization,
            inputFormatters: inputFormatters,
            onChanged: onChanged,
            style: style,
            cursorColor: AppColors.ink,
            decoration: InputDecoration(
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: hint,
              hintStyle: style.copyWith(color: AppColors.hint),
            ),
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
