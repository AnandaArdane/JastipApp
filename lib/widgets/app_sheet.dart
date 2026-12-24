import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';
import 'keyboard_guard.dart';

/// Lembar bawah (bottom sheet) bergaya papan opsi A: scrim gelap, sudut atas
/// 24, pegangan di tengah, naik 0,32 detik. Dipasang di dalam Stack layar
/// supaya toast tetap tampil di atasnya.
class AppSheet extends StatefulWidget {
  const AppSheet({
    super.key,
    required this.open,
    required this.onClose,
    this.child,
  });

  final bool open;
  final VoidCallback onClose;

  /// Isi sheet. Boleh null saat tertutup.
  final Widget? child;

  @override
  State<AppSheet> createState() => _AppSheetState();
}

class _AppSheetState extends State<AppSheet> {
  Widget? _last;

  @override
  void didUpdateWidget(AppSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sheet ditutup: lepas fokus supaya keyboard ikut turun.
    if (oldWidget.open && !widget.open) dismissKeyboard();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.child != null) _last = widget.child;
    final bottom = MediaQuery.paddingOf(context).bottom;
    // Isi sheet tetap terpasang (di luar layar) setelah ditutup; tanpa
    // ExcludeFocus isiannya masih bisa memegang fokus dan memunculkan keyboard.
    return Positioned.fill(
      child: ExcludeFocus(
        excluding: !widget.open,
        child: Stack(
          children: [
            IgnorePointer(
              ignoring: !widget.open,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onClose,
                child: AnimatedOpacity(
                  opacity: widget.open ? 1 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: const ColoredBox(
                    color: AppColors.scrim,
                    child: SizedBox.expand(),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: IgnorePointer(
                ignoring: !widget.open,
                child: AnimatedSlide(
                  offset: widget.open ? Offset.zero : const Offset(0, 1.04),
                  duration: AppMotion.sheet,
                  curve: AppMotion.sheetCurve,
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      10,
                      20,
                      28 + (bottom > 0 ? bottom - 12 : 0),
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(AppRadius.sheet),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 5,
                            decoration: BoxDecoration(
                              color: AppColors.grab,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.x6),
                        ?_last,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
