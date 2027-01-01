import 'package:flutter/gestures.dart';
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

/// Ketuk di mana pun di luar isian yang sedang aktif menutup keyboard,
/// termasuk saat yang diketuk tombol (Simpan, Edit, Batal, dan sebagainya).
///
/// Memakai Listener, bukan GestureDetector, karena tombol memenangkan
/// gestur ketuk sehingga GestureDetector di atasnya tidak pernah terpanggil.
/// Menggeser (scroll) tidak dihitung, jadi keyboard tidak turun saat daftar
/// digulir.
class TapOutsideToDismiss extends StatefulWidget {
  const TapOutsideToDismiss({super.key, required this.child});
  final Widget child;

  @override
  State<TapOutsideToDismiss> createState() => _TapOutsideToDismissState();
}

class _TapOutsideToDismissState extends State<TapOutsideToDismiss> {
  Offset? _down;

  void _onUp(PointerUpEvent e) {
    final down = _down;
    _down = null;
    if (down == null || (e.position - down).distance > kTouchSlop) return;
    final tap = e.position;
    // Tunggu ketukan diproses dulu: kalau yang diketuk isian lain, fokus
    // sudah pindah ke sana dan area isian itu memuat titik ketukan.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final focus = FocusManager.instance.primaryFocus;
      if (focus == null || !_isTextInput(focus)) return;
      if (!focus.rect.contains(tap)) focus.unfocus();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  bool _isTextInput(FocusNode node) =>
      node.context?.findAncestorWidgetOfExactType<EditableText>() != null ||
      node.context?.widget is EditableText;

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (e) => _down = e.position,
    onPointerUp: _onUp,
    onPointerCancel: (_) => _down = null,
    child: widget.child,
  );
}
