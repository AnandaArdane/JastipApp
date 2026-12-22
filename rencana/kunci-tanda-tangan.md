# Kunci tanda tangan APK

APK dari GitHub Actions ditandatangani dengan satu kunci tetap supaya versi baru
bisa dipasang di atas versi lama. Kunci disimpan di GitHub Secrets (repo ini
publik, jadi file kunci TIDAK boleh masuk repo).

Secret yang dibutuhkan (Settings > Secrets and variables > Actions):

| Nama | Isi |
|---|---|
| KEYSTORE_BASE64 | file `upload.jks` dalam base64 satu baris |
| KEYSTORE_PASSWORD | kata sandi keystore |
| KEY_ALIAS | `jastip` |
| KEY_PASSWORD | kata sandi kunci (sama dengan keystore) |

Simpan cadangan file `upload.jks` dan kata sandinya di tempat aman. Kalau hilang,
HP harus hapus-pasang lagi (dan data aplikasi hilang, jadi buat Cadangan dulu).
versionCode otomatis naik dari nomor run GitHub Actions.
