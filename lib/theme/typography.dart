// Tipografi opsi A.
// --ui   : "Plus Jakarta Sans" (variable font, sumbu wght 200–800)
// --mono : "JetBrains Mono" (angka uang, ukuran, nomor)

import 'package:flutter/widgets.dart';

import 'tokens.dart';

abstract final class AppFonts {
  static const ui = 'PlusJakartaSans';
  static const mono = 'JetBrainsMono';
}

/// Tinggi baris bawaan font seperti `line-height: normal` di browser: bagian
/// atas dan bawah huruf dibulatkan sendiri-sendiri ke piksel utuh. Tanpa
/// ini posisi teks bergeser sedikit demi sedikit dari mockup.
double _normalHeight(double size, double ascent, double descent) =>
    ((ascent * size).round() + (descent * size).round()) / size;

/// Spasi huruf dan tinggi baris selalu diisi. Kalau dibiarkan null, teks
/// mewarisi nilai Material dan jadi lebih lebar dan renggang dari mockup.
///
/// Buat TextStyle UI. Plus Jakarta Sans adalah variable font, jadi berat
/// diset lewat [FontVariation] juga supaya render-nya sama di Android & iOS.
TextStyle ui(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.ink,
  double? letterSpacingEm,
  double? height,
}) {
  return TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    color: color,
    letterSpacing: (letterSpacingEm ?? 0) * size,
    height: height ?? _normalHeight(size, 1.038, .222),
  );
}

/// Buat TextStyle mono (harga, ukuran, angka). Tersedia 500/600.
TextStyle mono(
  double size, {
  FontWeight weight = FontWeight.w500,
  Color color = AppColors.ink,
  double? letterSpacingEm,
  double? height,
}) {
  return TextStyle(
    fontFamily: AppFonts.mono,
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: (letterSpacingEm ?? 0) * size,
    height: height ?? _normalHeight(size, 1.02, .3),
  );
}

/// Gaya teks bernama, mengikuti papan opsi A.
abstract final class AppText {
  /// Judul header (nama bazaar).
  static final title = ui(18, weight: FontWeight.w800, letterSpacingEm: -.02);

  /// Judul layar/sheet besar.
  static final sheetTitle = ui(
    22,
    weight: FontWeight.w800,
    letterSpacingEm: -.02,
  );

  /// Label bagian (huruf kapital kecil).
  static final section = ui(
    11.5,
    weight: FontWeight.w800,
    color: AppColors.ink2,
    letterSpacingEm: .1,
  );

  /// Brand di kartu.
  static final brand = ui(
    11,
    weight: FontWeight.w800,
    color: AppColors.ink2,
    letterSpacingEm: .08,
  );

  /// Nama barang di kartu.
  static final itemName = ui(
    16,
    weight: FontWeight.w700,
    letterSpacingEm: -.01,
  );

  /// Harga di kartu.
  static final price = mono(16, weight: FontWeight.w600);

  /// Badge ukuran.
  static final sizeBadge = mono(
    11.5,
    weight: FontWeight.w600,
    height: 17 / 11.5,
  );

  /// Baris info kartu (variasi · pelanggan).
  static final meta = ui(13, color: AppColors.ink2);

  /// Chip filter.
  static final chip = ui(13, weight: FontWeight.w700, color: AppColors.label);
  static final chipCount = mono(13, weight: FontWeight.w500);

  /// Label kolom form.
  static final fieldLabel = ui(
    12,
    weight: FontWeight.w700,
    color: AppColors.label,
  );

  /// Teks isi.
  static final body = ui(14);
  static final bodySecondary = ui(13.5, color: AppColors.label, height: 1.45);
}
