// Design tokens yang diambil dari mockup v1 (catatan-jastip-v1.html).
// Semua nilai di sini harus sama persis dengan CSS mockup. Kalau mockup
// berubah, ubah di sini dulu, jangan hardcode warna/ukuran di widget.

import 'package:flutter/animation.dart';

/// Warna, dari CSS custom properties `:root` di mockup v1.
abstract final class AppColors {
  /// --surface: latar layar.
  static const surface = Color(0xFFF4F4F1);

  /// --tag: latar kartu/label pesanan, input, chip.
  static const tag = Color(0xFFFFFFFF);

  /// --ink: teks utama, chip aktif.
  static const ink = Color(0xFF141414);

  /// --ink-2: teks sekunder.
  static const ink2 = Color(0xFF6B6B66);

  /// --ink-3: teks tersier, placeholder.
  static const ink3 = Color(0xFFA3A39D);

  /// --line: garis/border.
  static const line = Color(0xFFE2E2DC);

  /// --brand: aksen utama.
  static const brand = Color(0xFFFF4F1F);

  /// Status "Sudah dicek (barang ada)".
  static const ada = Color(0xFF1D5BFF);

  /// Status "Beli barang".
  static const beli = Color(0xFF0E8A4F);

  /// Status "Barang tidak ada".
  static const kosong = Color(0xFFE5A100);

  /// Teks di atas latar [kosong].
  static const kosongInk = Color(0xFF3A2900);

  /// Status "Nggak jadi dibeli".
  static const batal = Color(0xFF9A9A94);

  /// Aksi berbahaya (hapus, dsb).
  static const danger = Color(0xFFD92D20);

  /// Latar kartu saat ditekan (.tag:active).
  static const tagPressed = Color(0xFFFAFAF8);
}

/// Jarak (padding/gap/margin) yang dipakai di mockup v1.
abstract final class AppSpace {
  static const double x1 = 2;
  static const double x2 = 4;
  static const double x3 = 6;
  static const double x4 = 8;
  static const double x5 = 10;
  static const double x6 = 12;
  static const double x7 = 14;
  static const double x8 = 16;
  static const double x9 = 18;

  /// Padding horizontal layar (header, search, chips).
  static const double screenH = 16;

  /// Padding horizontal list (.scroll).
  static const double listH = 12;

  /// Jarak antar kartu di list.
  static const double listGap = 6;

  /// Ruang bawah list supaya tidak ketutup tab bar/FAB.
  static const double listBottom = 110;
}

/// Radius sudut.
abstract final class AppRadius {
  /// .size badge.
  static const double xs = 4;

  /// Tombol ukuran, chip, input kecil.
  static const double sm = 8;

  /// Kartu pesanan (.tag), search, stats.
  static const double md = 10;

  /// Kartu besar, textarea, panel.
  static const double lg = 12;
}

/// Tinggi komponen.
abstract final class AppSize {
  static const double search = 40;
  static const double chip = 32;
  static const double sizeButton = 40;
  static const double sizeButtonMinW = 44;
  static const double inputSmall = 38;
  static const double tapMin = 44;
}

/// Durasi & kurva animasi dari mockup.
abstract final class AppMotion {
  /// Transisi kartu saat di-swipe: cubic-bezier(.2,.9,.3,1) .22s.
  static const tagSlide = Duration(milliseconds: 220);
  static const tagCurve = Cubic(0.2, 0.9, 0.3, 1);

  /// Ringkasan header buka/tutup: .25s ease.
  static const expand = Duration(milliseconds: 250);
}
