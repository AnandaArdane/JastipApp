// Tipografi dari mockup v1.
// --ui   : "Plus Jakarta Sans" (variable font, sumbu wght 200–800)
// --mono : "IBM Plex Mono" (angka, harga, ukuran; tabular-nums)

import 'package:flutter/widgets.dart';

import 'tokens.dart';

abstract final class AppFonts {
  static const ui = 'PlusJakartaSans';
  static const mono = 'IBMPlexMono';
}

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
    letterSpacing: letterSpacingEm == null ? null : letterSpacingEm * size,
    height: height,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// Buat TextStyle mono (harga, ukuran, angka). Tersedia 400/500/600.
TextStyle mono(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.ink,
  double? letterSpacingEm,
  double? height,
}) {
  return TextStyle(
    fontFamily: AppFonts.mono,
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacingEm == null ? null : letterSpacingEm * size,
    height: height,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// Gaya teks bernama, dipetakan 1:1 ke class di mockup v1.
abstract final class AppText {
  /// .sum .t — judul header.
  static final title = ui(17, weight: FontWeight.w800, letterSpacingEm: -.02);

  /// .grp h3 — judul grup (uppercase).
  static final groupTitle = ui(
    12,
    weight: FontWeight.w800,
    letterSpacingEm: .1,
  );

  /// .brand — brand di kartu (uppercase).
  static final brand = ui(
    10.5,
    weight: FontWeight.w800,
    color: AppColors.ink2,
    letterSpacingEm: .09,
  );

  /// .name — nama barang di kartu.
  static final itemName = ui(
    15,
    weight: FontWeight.w600,
    letterSpacingEm: -.01,
    height: 1.3,
  );

  /// .price — harga di kartu.
  static final price = mono(
    17,
    weight: FontWeight.w600,
    letterSpacingEm: -.02,
    height: 1.3,
  );

  /// .size — badge ukuran.
  static final sizeBadge = mono(11, weight: FontWeight.w600, height: 16 / 11);

  /// .meta — baris info (nama customer, variasi).
  static final meta = ui(12.5, color: AppColors.ink2);

  /// .chip — filter chip.
  static final chip = ui(12.5, weight: FontWeight.w700, color: AppColors.ink2);

  /// .chip .n — angka di chip.
  static final chipCount = mono(11.5, weight: FontWeight.w500);

  /// .search input.
  static final search = ui(14.5);

  /// .stats b / span.
  static final statValue = mono(14, weight: FontWeight.w600);
  static final statLabel = ui(
    10.5,
    weight: FontWeight.w600,
    color: AppColors.ink2,
  );

  /// .rp-hero .big — angka besar di laporan.
  static final reportBig = mono(
    34,
    weight: FontWeight.w600,
    letterSpacingEm: -.03,
    height: 1.1,
  );

  /// Teks body umum.
  static final body = ui(14);
  static final bodySecondary = ui(13, color: AppColors.ink2);
}
