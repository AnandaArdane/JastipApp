# JastipApp — Catatan Jastip Abaya

Aplikasi Flutter (Android & iOS) untuk mencatat pesanan jastip abaya dan membuat laporan.

Referensi desain: **mockup v1** (`catatan-jastip-v1.html`). Tampilan harus sama persis dengan mockup di kedua platform.

## Fitur yang direncanakan

- Catat pesanan: brand, nama barang, ukuran, variasi, harga & fee jastip (opsional, wajib saat beli), customer diambil dari kontak HP
- Alur status: baru → sudah dicek (barang ada) → beli barang, atau barang tidak ada / nggak jadi dibeli
- Bazaar / event belanja
- Laporan

## Struktur

```
lib/
  main.dart
  app/app.dart          # MaterialApp + layar sementara (preview token)
  theme/
    tokens.dart         # warna, jarak, radius, ukuran, animasi dari mockup v1
    typography.dart     # Plus Jakarta Sans (UI) + IBM Plex Mono (angka)
    app_theme.dart      # ThemeData yang dikunci ke token
assets/fonts/           # font dibundel (lisensi OFL), tidak perlu internet
```

Aturan: jangan hardcode warna/ukuran di widget, selalu pakai token di `lib/theme/`.

## Menjalankan

```bash
flutter pub get
flutter run
```

Dibuat dengan Flutter 3.50 (stable).
