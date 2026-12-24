import 'package:flutter/widgets.dart';

/// Tutup keyboard dan lepas fokus isian yang sedang aktif.
void dismissKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

/// Mencegah keyboard muncul sendiri di iOS.
///
/// Flutter mengingat isian terakhir yang fokus di tiap layar. Saat sebuah
/// layar ditutup (pop), layar di bawahnya mengembalikan fokus ke isian itu,
/// dan iOS langsung membuka keyboard walau pengguna tidak mengetuk apa pun.
/// Pengamat ini melepas fokus setiap kali layar dibuka atau ditutup.
class KeyboardDismissObserver extends NavigatorObserver {
  void _release() {
    dismissKeyboard();
    // Pemulihan fokus layar di bawah terjadi setelah frame ini, jadi lepas
    // sekali lagi sesudahnya.
    WidgetsBinding.instance.addPostFrameCallback((_) => dismissKeyboard());
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _release();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _release();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _release();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _release();
}

/// Ketuk di luar isian menutup keyboard (kebiasaan umum di iOS).
class TapOutsideToDismiss extends StatelessWidget {
  const TapOutsideToDismiss({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onTap: dismissKeyboard,
    child: child,
  );
}
