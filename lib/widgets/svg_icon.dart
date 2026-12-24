import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Ikon garis dari mockup (SVG viewBox 24, stroke bulat). [body] adalah isi
/// `<svg>` persis seperti di mockup, supaya bentuknya identik di semua OS.
class SvgIcon extends StatelessWidget {
  const SvgIcon(
    this.body, {
    super.key,
    required this.size,
    required this.color,
    this.strokeWidth = 2,
  });

  final String body;
  final double size;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
      'stroke="#000" stroke-width="$strokeWidth" stroke-linecap="round" '
      'stroke-linejoin="round">$body</svg>',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

/// Kumpulan ikon garis (viewBox 24) yang dipakai di aplikasi.
abstract final class Icons24 {
  static const search =
      '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>';
  static const back = '<path d="m15 6-6 6 6 6"/>';
  static const chevronRight = '<path d="m9 6 6 6-6 6"/>';
  static const chevronDown = '<path d="m6 9 6 6 6-6"/>';
  static const add = '<path d="M12 5v14M5 12h14"/>';
  static const close = '<path d="M7 7l10 10M17 7 7 17"/>';
  static const check = '<path d="m5 12 4.5 4.5L19 7"/>';
  static const trash = '<path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"/>';
  static const tabOrders =
      '<path d="M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01"/>';
  static const tabShop =
      '<path d="M5 8h14l-1 12H6L5 8Z"/><path d="M9 8V6a3 3 0 0 1 6 0v2"/>';
  static const whatsapp =
      '<path d="M3 21l1.6-4.7A8.5 8.5 0 1 1 8 19.6L3 21z"/><path d="M9 9.5c.3 2 2.5 4.2 4.7 4.8l1.3-1.3-1.8-1-.8.7c-.8-.4-1.5-1.1-1.9-1.9l.7-.8-1-1.8z"/>';
  static const settings =
      '<path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/><circle cx="12" cy="12" r="3"/>';
  static const tabReport = '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>';
}
