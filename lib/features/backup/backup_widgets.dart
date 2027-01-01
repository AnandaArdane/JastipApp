import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/svg_icon.dart';

/// Baris judul layar dengan tombol kembali.
class BackupHeader extends StatelessWidget {
  const BackupHeader(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + 6;
    final row = Row(
      children: [
        PressScale(
          onTap: () => Navigator.of(context).maybePop(),
          semanticLabel: 'Kembali',
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SvgIcon(Icons24.back, size: 24, color: Color(0xFFFFFFFF)),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: ui(
                  20,
                  weight: FontWeight.w800,
                  letterSpacingEm: -.02,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: AppText.bodySecondary.copyWith(
                    color: AppColors.onMainDim,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -16,
          right: -16,
          top: -top,
          bottom: 0,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.main,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
            ),
          ),
        ),
        Padding(padding: const EdgeInsets.only(bottom: 16), child: row),
      ],
    );
  }
}

/// Kartu putih berbingkai.
class BackupCard extends StatelessWidget {
  const BackupCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.tag,
    this.borderColor = AppColors.line,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: borderColor),
      borderRadius: BorderRadius.circular(AppRadius.card + 4),
    ),
    child: child,
  );
}

/// Tombol lebar: [primary] hitam penuh, selain itu berbingkai.
class BigButton extends StatelessWidget {
  const BigButton(
    this.label, {
    super.key,
    required this.onTap,
    this.primary = true,
    this.busy = false,
  });
  final String label;
  final VoidCallback? onTap;
  final bool primary;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    final fg = primary ? const Color(0xFFFFFFFF) : AppColors.ink;
    return PressScale(
      onTap: off || busy ? null : onTap,
      semanticLabel: label,
      child: Opacity(
        opacity: off ? .4 : 1,
        child: Container(
          height: primary ? AppSize.buttonPrimary : AppSize.buttonSecondary,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primary ? AppColors.main : null,
            border: primary
                ? null
                : Border.all(color: AppColors.ink, width: AppSize.line),
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          child: busy
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
                )
              : Text(
                  label,
                  style: ui(16, weight: FontWeight.w800, color: fg),
                ),
        ),
      ),
    );
  }
}

/// Saklar hidup/mati.
class SwitchBox extends StatelessWidget {
  const SwitchBox({
    super.key,
    required this.on,
    required this.onChanged,
    required this.label,
  });
  final bool on;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: () => onChanged(!on),
    semanticLabel: label,
    child: SizedBox(
      width: 56,
      height: 44,
      child: Center(
        child: AnimatedContainer(
          duration: AppMotion.press,
          width: 48,
          height: 28,
          padding: const EdgeInsets.all(3),
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: on ? AppColors.beli : AppColors.grab,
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
      ),
    ),
  );
}

/// Pilihan berbentuk kartu dengan bulatan radio.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
    this.badge,
    this.disabled = false,
  });
  final String title;
  final String body;
  final bool selected;
  final VoidCallback? onTap;
  final String? badge;
  final bool disabled;

  @override
  Widget build(BuildContext context) => PressScale(
    onTap: disabled ? null : onTap,
    semanticLabel: title,
    child: Opacity(
      opacity: disabled ? .55 : 1,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.tag,
          border: Border.all(
            color: selected ? AppColors.main : AppColors.line,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(AppRadius.card + 4),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 22,
              height: 22,
              margin: const EdgeInsets.only(top: 1),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.main, width: 2),
              ),
              child: selected
                  ? const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.main,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(title, style: ui(16, weight: FontWeight.w800)),
                      if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: disabled ? AppColors.chip : AppColors.beli,
                            borderRadius: BorderRadius.circular(AppRadius.chip),
                          ),
                          child: Text(
                            badge!,
                            style: ui(
                              12,
                              weight: FontWeight.w800,
                              color: disabled
                                  ? AppColors.main
                                  : const Color(0xFFFFFFFF),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(body, style: AppText.bodySecondary),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Kolom kata sandi (disembunyikan), kotak 46 tinggi.
class PasswordField extends StatelessWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.hint,
    this.error,
    this.onChanged,
  });
  final TextEditingController controller;
  final String hint;
  final String? error;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        height: AppSize.input,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.tag,
          border: Border.all(
            color: error == null ? AppColors.line : AppColors.danger,
            width: AppSize.line,
          ),
          borderRadius: BorderRadius.circular(AppRadius.input),
        ),
        child: Semantics(
          label: hint,
          child: TextField(
            controller: controller,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            onChanged: onChanged,
            style: ui(15),
            cursorColor: AppColors.ink,
            decoration: InputDecoration(
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              hintText: hint,
              hintStyle: ui(15, color: AppColors.ink3),
            ),
          ),
        ),
      ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 2),
          child: Text(
            error!,
            style: ui(13, color: AppColors.danger, weight: FontWeight.w600),
          ),
        ),
    ],
  );
}

String fileStamp(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
