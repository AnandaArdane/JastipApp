// Design tokens opsi A (kanvas "Catatan Jastip, desain ulang", baris pertama;
// spesifikasi: mockup/opsi-a-spec.md). Jangan hardcode warna/ukuran di widget,
// ubah di sini.

import 'package:flutter/animation.dart';

/// Warna.
abstract final class AppColors {
  /// Latar layar dan sheet.
  static const surface = Color(0xFFF5F1EA);

  /// Latar kartu, input, chip tidak aktif.
  static const tag = Color(0xFFFFFFFF);

  /// Teks utama, chip aktif, tombol utama.
  static const ink = Color(0xFF1D1B18);

  /// Teks sekunder.
  static const ink2 = Color(0xFF6B655C);

  /// Label form (sedikit lebih gelap dari ink2).
  static const label = Color(0xFF5E584F);

  /// Teks tersier, garis putus status "Belum dicek", border status Batal.
  static const ink3 = Color(0xFFA39C90);

  /// Teks contoh di kolom isian.
  static const hint = Color(0xFF757575);

  /// Garis/border kartu dan input.
  static const line = Color(0xFFE4DED3);

  /// Garis tipis antar baris dalam daftar.
  static const rowLine = Color(0xFFEEE9E0);

  /// Latar tombol/chip netral (Ganti, chip fee, tombol tutup).
  static const chip = Color(0xFFECE6DC);

  /// Alas pilihan tampilan (Per barang / Per pelanggan).
  static const segment = Color(0xFFE9E3D8);

  /// Kaki kartu pelanggan.
  static const cardFoot = Color(0xFFFBF9F5);

  /// Latar dan garis ikon WhatsApp.
  static const waBg = Color(0xFFE7F5E1);
  static const waInk = Color(0xFF0F5A2F);

  /// Pegangan sheet.
  static const grab = Color(0xFFCFC7B9);

  /// Aksen oranye bata, hanya untuk tombol tambah.
  static const brand = Color(0xFFC2410C);

  /// Status Ada.
  static const ada = Color(0xFF1E56D0);

  /// Status Dibeli (juga angka fee).
  static const beli = Color(0xFF127A45);

  /// Status Kosong.
  static const kosong = Color(0xFFF6C344);

  /// Teks di atas latar [kosong] dan banner peringatan.
  static const kosongInk = Color(0xFF3A2900);

  /// Peringatan lembut (latar "Harga belum", banner).
  static const warnBg = Color(0xFFFFF4D1);
  static const warnInk = Color(0xFF8A6A00);

  /// Bahaya.
  static const danger = Color(0xFFB42318);
  static const dangerBg = Color(0xFFFDECEA);

  /// Avatar kontak yang belum pernah titip.
  static const avatar = Color(0xFFD9D2C5);

  /// Penanda "Pernah titip".
  static const knownInk = Color(0xFF1E4FBF);
  static const knownBg = Color(0xFFE3EBFD);

  /// Scrim di belakang sheet.
  static const scrim = Color(0x731D1B18);
}

/// Jarak.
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

  /// Padding horizontal layar.
  static const double screenH = 16;

  /// Ruang bawah list supaya tidak ketutup tab bar.
  static const double listBottom = 110;
}

/// Radius sudut.
abstract final class AppRadius {
  static const double xs = 5;
  static const double badge = 7;
  static const double chip = 10;
  static const double input = 12;
  static const double box = 14;
  static const double card = 16;
  static const double button = 16;
  static const double sheet = 24;
}

/// Tinggi komponen (target sentuh minimal 44).
abstract final class AppSize {
  static const double chip = 34;
  static const double input = 46;

  /// Garis 1,5px di mockup: browser membulatkannya ke bawah ke titik layar
  /// utuh, jadi 4/3 di HP dengan 3 titik per piksel.
  static const double line = 4 / 3;
  static const double inputLarge = 50;
  static const double buttonPrimary = 54;
  static const double buttonSecondary = 52;
  static const double tapMin = 44;
  static const double tab = 50;
  static const double add = 50;
  static const double addWidth = 60;
}

/// Gerak.
abstract final class AppMotion {
  /// Tombol mengecil saat ditekan: .12s ease.
  static const press = Duration(milliseconds: 120);

  /// Sheet naik: .32s cubic-bezier(.2,.9,.25,1).
  static const sheet = Duration(milliseconds: 320);
  static const sheetCurve = Cubic(0.2, 0.9, 0.25, 1);

  /// Stiker status "menampar" saat berubah.
  static const slap = Duration(milliseconds: 180);
}
