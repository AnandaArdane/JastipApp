import 'dart:async';

import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'press_scale.dart';

/// Pesan singkat di bawah layar, dengan tombol "Urungkan" kalau ada.
class ToastMessage {
  const ToastMessage(this.text, {this.onUndo});

  final String text;
  final VoidCallback? onUndo;
}

/// Mengatur toast: satu pesan sekali tampil, hilang sendiri.
class ToastController extends ChangeNotifier {
  ToastMessage? _current;
  Timer? _timer;

  ToastMessage? get current => _current;

  void show(String text, {VoidCallback? onUndo}) {
    _timer?.cancel();
    _current = ToastMessage(text, onUndo: onUndo);
    notifyListeners();
    // Pesan dengan Urungkan diberi waktu lebih lama.
    _timer = Timer(
      Duration(milliseconds: onUndo == null ? 2000 : 4000),
      dismiss,
    );
  }

  void dismiss() {
    _timer?.cancel();
    if (_current == null) return;
    _current = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// Tampilan toast; letakkan di dalam Stack layar.
class AppToast extends StatelessWidget {
  const AppToast({super.key, required this.controller, this.bottom = 100});

  final ToastController controller;

  /// Jarak dari tepi bawah (di atas tab bar atau tombol simpan).
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final t = controller.current;
        return Positioned(
          left: 16,
          right: 16,
          bottom: bottom + MediaQuery.paddingOf(context).bottom,
          child: IgnorePointer(
            ignoring: t == null,
            child: AnimatedOpacity(
              opacity: t == null ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              child: t == null
                  ? const SizedBox(height: 48)
                  : _Body(t, controller),
            ),
          ),
        );
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.t, this.controller);

  final ToastMessage t;
  final ToastController controller;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: EdgeInsets.fromLTRB(16, 0, t.onUndo == null ? 16 : 6, 0),
        decoration: BoxDecoration(
          color: AppColors.main,
          borderRadius: BorderRadius.circular(AppRadius.box),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                t.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ui(
                  14,
                  weight: FontWeight.w600,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
            ),
            if (t.onUndo != null)
              PressScale(
                onTap: () {
                  controller.dismiss();
                  t.onUndo!();
                },
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  child: Text(
                    'Urungkan',
                    style: ui(
                      13.5,
                      weight: FontWeight.w800,
                      color: AppColors.kosong,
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
