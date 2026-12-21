# Setup Google Cloud untuk Ekspor ke Google Sheets

Kode sudah siap. Yang tersisa hanya kredensial dari akun Google Nan. Total sekitar 15 menit. Scope yang dipakai hanya `drive.file` (aplikasi hanya melihat folder "Jastip" dan file yang dibuatnya sendiri), jadi tidak perlu verifikasi Google.

## 1. Project dan Drive API
1. Buka https://console.cloud.google.com, buat project baru (mis. "Jastip").
2. APIs & Services > Library > cari **Google Drive API** > Enable.

## 2. Layar persetujuan (OAuth consent screen)
1. APIs & Services > OAuth consent screen (Google Auth Platform) > User type **External**.
2. Isi nama aplikasi dan email. Biarkan status **Testing**.
3. Audience > **Test users** > tambahkan email Google yang akan dipakai login (maks. 100). Tanpa ini login ditolak.
4. Data Access > Add scope `.../auth/drive.file`.

Catatan: di mode Testing token login kedaluwarsa tiap 7 hari, jadi sesekali diminta masuk lagi. Itu wajar.

## 3. Keystore tetap (Android, wajib bila APK dari GitHub Actions)
Build GitHub Actions membuat debug key baru setiap kali, jadi SHA-1 berubah dan login gagal. Buat satu keystore tetap sekali saja:

    keytool -genkeypair -v -keystore jastip.jks -alias jastip -keyalg RSA -keysize 2048 -validity 10000

Simpan file dan sandinya baik-baik (jangan di-commit). Lalu lihat SHA-1:

    keytool -list -v -keystore jastip.jks -alias jastip

Di GitHub repo > Settings > Secrets and variables > Actions, tambahkan **secrets**:
- `ANDROID_KEYSTORE_BASE64` = hasil `base64 -w0 jastip.jks`
- `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` (jastip), `ANDROID_KEY_PASSWORD`

Catatan: APK yang sudah terpasang dengan debug key lama harus di-uninstall dulu sebelum memasang APK bertanda tangan baru (data lokal hilang, pulihkan dari cadangan).

## 4. OAuth client
Credentials > Create credentials > OAuth client ID:
1. **Android**: package name `id.jastip.jastip_app`, SHA-1 dari langkah 3.
2. **Web application** (tanpa redirect URI): salin **Client ID**-nya. Ini yang dipakai aplikasi (`serverClientId`); Android mencocokkan klien Android lewat package + SHA-1.
3. (iPhone, nanti) **iOS**: bundle ID aplikasi.

Di GitHub > Settings > Secrets and variables > Actions > tab **Variables**, buat `GOOGLE_SERVER_CLIENT_ID` = Client ID Web tadi (bukan rahasia). Untuk build lokal:

    flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com

## 5. iPhone (hanya bila iOS dirilis)
Tambahkan di `ios/Runner/Info.plist`: `GIDClientID` = client ID iOS, dan URL scheme = "reversed client ID" (`com.googleusercontent.apps.xxxx`).

## 6. Uji
Pengaturan (ikon gear) > Cadangan data > Ekspor untuk dibaca > Google Sheets > Ekspor. Pertama kali muncul pilih akun dan izin Drive, lalu Sheet terbuka. Cek di Drive: folder "Jastip" berisi "Laporan Jastip".

## Masalah umum
- Login gagal "developer error"/`clientConfigurationError`: SHA-1 atau package name di klien Android tidak cocok, atau `GOOGLE_SERVER_CLIENT_ID` kosong/salah.
- "Google menolak akses (403)": Drive API belum aktif, atau akun belum jadi test user.
- Mode "timpa" membuat Sheet baru bila Sheet lama dihapus atau tidak terlihat aplikasi (mis. setelah pulihkan di HP lain).
