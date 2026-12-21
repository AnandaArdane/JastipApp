# Ekspor ke Google Sheets lewat Apps Script (tanpa Google Cloud)

Aplikasi mengirim data laporan (JSON lewat HTTPS POST) ke web app Apps Script milik Anda. Skrip berjalan di akun Google Anda dan menulis ke Sheet Anda. Tidak ada server sendiri, tidak ada OAuth, keystore, atau Google Cloud Console.

## Pasang (sekali, sekitar 3 menit)
Di aplikasi: Pengaturan (gear) > Cadangan data > Ekspor untuk dibaca > Google Sheets > Atur Google Sheets. Layar itu memandu langkah berikut:
1. Buka https://sheets.new (Sheet kosong).
2. Ekstensi > Apps Script, hapus isinya.
3. Tekan **Salin skrip** di aplikasi (token rahasia sudah terisi), tempel, simpan. (Skrip yang sama ada di `apps_script/Code.gs`; ganti `__TOKEN__` sendiri bila menempel manual.)
4. Terapkan > Deployment baru > Aplikasi web. Jalankan sebagai: **Saya**. Yang memiliki akses: **Siapa saja**. Setujui izin (Google menampilkan peringatan "belum diverifikasi" untuk skrip sendiri: Lanjutan > Buka).
5. Salin URL (berakhiran `/exec`), tempel di aplikasi, **Simpan dan uji**.

## Cara kerja
- **Perbarui satu Sheet**: tab Titipan, Bazaar, Biaya, Rekap brand, Pelanggan di Sheet yang dipasangi skrip dikosongkan lalu diisi ulang. Tab lain milik Anda tidak disentuh.
- **Sheet bertanggal**: skrip membuat file Google Sheet baru "Laporan Jastip YYYY-MM-DD HH.mm" di Drive Anda.
- Nomor WA dan teks berbentuk angka/rumus ditulis sebagai teks (angka nol di depan tidak hilang).

## Keamanan
- Siapa pun yang tahu URL bisa memanggilnya, tetapi skrip menolak bila token tidak cocok. Token acak 24 karakter, dibuat aplikasi dan tertanam di skrip Anda. Jangan bagikan URL dan skrip.
- Kebocoran token: tekan **Putuskan** di aplikasi (token baru dibuat), salin skrip baru, deploy ulang.
- Data hanya dikirim ke URL yang Anda tempel (HTTPS).

## Mengubah skrip
Setelah mengganti isi skrip, pilih Terapkan > Kelola deployment > Edit > Versi baru. URL tetap sama.

## Masalah umum
- "Jawaban bukan dari skrip Jastip": URL salah (harus `/exec`, bukan `/dev`) atau akses belum "Siapa saja".
- "Token tidak cocok": skrip di Sheet memakai token lama; salin ulang dari aplikasi dan deploy versi baru.
- Ekspor lambat: Apps Script bisa butuh beberapa detik.
