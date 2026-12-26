import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Tebal garis ikon dalam piksel layar, sama di semua ukuran ikon supaya
/// satu layar terlihat seragam. [regular] untuk hampir semua ikon, [strong]
/// untuk ikon yang aktif, tombol utama, dan centang di lencana kecil.
enum IconWeight {
  regular(1.8),
  strong(2.4);

  const IconWeight(this.px);
  final double px;
}

/// Ikon garis (SVG viewBox 24, stroke bulat). [body] adalah isi `<svg>`,
/// supaya bentuknya identik di semua OS.
class SvgIcon extends StatelessWidget {
  const SvgIcon(
    this.body, {
    super.key,
    required this.size,
    required this.color,
    this.weight = IconWeight.regular,
  });

  final String body;
  final double size;
  final Color color;
  final IconWeight weight;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
      'stroke="#000" stroke-width="${weight.px * 24 / size}" stroke-linecap="round" '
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
  static const trash =
      '<path d="M4 7h16"/><path d="M9 7V4.5h6V7"/><path d="M6 7l1 12.5a1 1 0 0 0 1 .9h8a1 1 0 0 0 1-.9L18 7"/><path d="M10 11v6M14 11v6"/>';
  static const tabOrders =
      '<path d="M9 4h6a1 1 0 0 1 1 1v1.5H8V5a1 1 0 0 1 1-1z"/><path d="M8 5.5H7a2 2 0 0 0-2 2V19a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V7.5a2 2 0 0 0-2-2h-1"/><path d="M9 12h6M9 16h4"/>';
  static const tabShop =
      '<path d="M5 8h14l-1 12H6L5 8Z"/><path d="M9 8V6a3 3 0 0 1 6 0v2"/>';
  static const whatsapp =
      '<path d="M3 21l1.6-4.7A8.5 8.5 0 1 1 8 19.6L3 21z"/><path fill="#000" stroke-width="1.3" d="M9.4 8.2l1.5 2.1-.8.9c.7 1.4 1.7 2.4 3.1 3.1l.9-.8 2.1 1.5-.5.7c-.3.4-.9.6-1.5.4-2.4-.8-4.4-2.8-5.2-5.2-.2-.6 0-1.2.4-1.5z"/>';
  static const settings =
      '<path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/><circle cx="12" cy="12" r="3"/>';
  static const tabReport = '<path d="M5 20v-8M12 20V5M19 20v-5"/>';
  static const send =
      '<path d="M14.5 21.7a.5.5 0 0 0 .94-.02l6.5-19a.5.5 0 0 0-.63-.64l-19 6.5a.5.5 0 0 0-.03.94l7.93 3.18a2 2 0 0 1 1.1 1.1z"/><path d="m21.85 2.15-10.94 10.94"/>';
  static const checkboxOff =
      '<rect x="4" y="4" width="16" height="16" rx="4"/>';
  static const checkboxOn =
      '<rect x="4" y="4" width="16" height="16" rx="4"/><path d="m8.5 12.2 2.5 2.5 4.5-5"/>';
}
