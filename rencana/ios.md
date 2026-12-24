# Versi iOS (iPhone)

Kode Dart sudah sama untuk Android dan iOS (SQLite, kontak, share, url_launcher).
Folder `ios/` sudah ada: izin kontak (`NSContactsUsageDescription`) terpasang,
target minimal iOS 15, bundle id `id.jastip.jastipApp`.

## Yang sudah disiapkan
- Workflow `.github/workflows/ios-build.yml` (jalankan manual lewat tab Actions,
  atau otomatis di PR yang menyentuh `ios/` / `lib/`). Hasilnya file
  `jastip-abaya-unsigned.ipa` di Artifacts.

## Cara memasang di iPhone
Butuh Mac untuk build bertanda tangan, atau pakai jalur tanpa Mac:
1. **Tanpa Mac, gratis:** unduh `.ipa` dari Artifacts, pasang dengan
   Sideloadly/AltStore memakai Apple ID biasa. Aplikasi berlaku 7 hari, lalu
   harus dipasang ulang.
2. **TestFlight/App Store:** perlu Apple Developer Program (US$99/tahun).
   Tambahkan sertifikat, provisioning profile, dan App Store Connect API key ke
   GitHub Secrets (atau pakai Codemagic), lalu ganti `--no-codesign` dengan
   `flutter build ipa`.

## Yang belum bisa diuji di sini
Lingkungan ini Linux, jadi build iOS dan tampilan di iPhone belum dicoba.
Langkah pertama: jalankan workflow "Build iOS" dan lihat apakah lolos.

## Status kode iOS (setelah PR #20 dan #21)
- Branch ini sudah digabung dengan `main` terbaru (tampilan mockup, font, Pengaturan, judul struk).
- Nama aplikasi di iPhone: "Catatan Jastip".
- Tidak ada kode khusus Android di `lib/`; semua plugin punya dukungan iOS.
- Ikon aplikasi masih ikon bawaan Flutter (sama seperti Android); ganti kalau sudah ada desain ikon.
- Belum terbukti sampai ada build di macOS: kompilasi Xcode, izin kontak di iPhone,
  dan tampilan font di layar iPhone.

## Build di Mac sendiri (jalur yang dipilih)
1. `git checkout claude/project-thread-8rrsh6 && flutter pub get`
2. `open ios/Runner.xcworkspace`, lalu Runner > Signing & Capabilities:
   centang "Automatically manage signing" dan pilih Team (Apple ID biasa cukup).
   Kalau bundle id `id.jastip.jastipApp` sudah dipakai orang lain, ganti ke id unik.
3. Colok iPhone, aktifkan Developer Mode, lalu `flutter run --release`.
4. Pertama kali: di iPhone buka Pengaturan > Umum > VPN & Manajemen Perangkat dan percayai profil developer.
5. Kalau ada error, kirim pesannya ke thread ini supaya diperbaiki.

## Build di Codemagic (tanpa Mac)
Daftar di codemagic.io dengan akun GitHub, tambahkan repo ini, pilih workflow
"iOS tanpa tanda tangan" (dari `codemagic.yaml`), lalu Start new build. Hasilnya
`.ipa` tanpa tanda tangan: tetap dipasang lewat Sideloadly/AltStore di laptop
(Apple ID gratis, berlaku 7 hari).
