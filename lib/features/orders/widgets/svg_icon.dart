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

/// Kumpulan ikon yang dipakai layar daftar pesanan.
abstract final class Icons24 {
  static const search =
      '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>';
  static const back = '<path d="m15 6-6 6 6 6"/>';
  static const chevronRight = '<path d="m9 6 6 6-6 6"/>';
  static const add = '<path d="M12 5v14M5 12h14"/>';
  static const tabOrders =
      '<path d="M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01"/>';
  static const tabShop =
      '<path d="M5 8h14l-1 12H6L5 8Z"/><path d="M9 8V6a3 3 0 0 1 6 0v2"/>';
  static const tabCustomers =
      '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20a6.5 6.5 0 0 1 13 0M16 4.5a3.5 3.5 0 0 1 0 7M18 14a6 6 0 0 1 3.5 6"/>';
  static const tabReport = '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>';
}
