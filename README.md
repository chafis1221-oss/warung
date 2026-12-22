# Warung Mama Fahri — Client Flutter Katalog

Aplikasi Android Flutter untuk katalog produk Warung Mama Fahri dengan fitur CRUD biasa:
lihat produk, cari, filter kategori, urutkan, tambah, edit, hapus, dan upload gambar.
Tanpa login, tanpa panel admin terpisah, tanpa kalkulator.

- Warna: biru langit (`#0EA5E9`)
- Package ID: `com.warungmamafahri.katalog`
- Server default: `http://192.168.1.21:8089`
- Cache offline: Hive
- Build APK: GitHub Actions (tidak perlu toolchain Flutter lokal)

## Fitur

- Home: grid produk lazy, pencarian lokal dengan debounce, chip kategori, urutan nama/harga.
- Cache-first: produk dari cache langsung tampil, sinkronisasi versi berjalan di background.
- Online/offline: banner mode offline, data cache tetap terbaca, aksi tulis dinonaktifkan.
- Detail produk: gambar, harga, kategori, waktu update, tombol Edit dan Hapus.
- Form tambah/edit: validasi, format harga ribuan, pilih gambar kamera/galeri, preview.
- Upload gambar: field multipart `gambar`, kompres client maks 1600 px, server resize 300x300 JPEG.
- Sinkronisasi: cek `/api/products/version` saat mulai, resume, pull-to-refresh, dan tiap 60 detik saat foreground.
- Pengaturan: ubah URL server, tes `/health`, reset ke default `192.168.1.21:8089`, hapus cache.

## Kontrak API yang dipakai

| Method | Endpoint | Kegunaan |
|---|---|---|
| GET | `/health` | Tes koneksi |
| GET | `/api/products/version` | Cek hash versi katalog |
| GET | `/api/products` | Ambil semua produk (array) |
| POST | `/api/products` | Tambah produk `{nama, harga, kategori}` |
| PUT | `/api/products/:id` | Ubah produk `{nama, harga, kategori}` |
| DELETE | `/api/products/:id` | Hapus produk |
| POST | `/api/products/:id/image` | Upload gambar multipart field `gambar` |
| GET | `/images/:filename` | Gambar produk |

Error API `{error, code, message}` ditampilkan ke pengguna. `409` untuk nama duplikat,
`413` untuk file terlalu besar, `429` untuk rate limit, dan error jaringan masuk mode offline.

## Build lewat GitHub Actions

Workflow ada di `.github/workflows/build-apk.yml`.

1. Buat repository GitHub kosong (atau pakai repo yang diinginkan).
2. Push folder project ini ke branch `main`:
   ```bash
   git init -b main
   git add .
   git commit -m "Initial Flutter katalog client"
   git remote add origin https://github.com/USERNAME/REPO.git
   git push -u origin main
   ```
3. Buka tab **Actions** → workflow **Build APK** → **Run workflow** untuk build manual.
4. Setelah selesai, unduh APK dari bagian **Artifacts**: `warung-mama-fahri-apk-<run_number>`.
5. Untuk membuat GitHub Release otomatis:
   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```

Workflow akan menjalankan `flutter analyze`, `flutter test`, lalu build APK release universal.
APK memakai debug signing jika release keystore belum diatur, sehingga tetap bisa di-install di HP.

### Signing release (opsional, untuk Play Store)

Tambahkan secrets di **Settings → Secrets and variables → Actions**:

- `ANDROID_KEYSTORE_BASE64` — isi file `.jks` yang di-encode base64
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Jika `ANDROID_KEYSTORE_BASE64` diisi, workflow membuat `android/key.properties` dan
`android/app/release.keystore` sementara saat build. File tersebut tidak pernah di-commit.

## Menjalankan di perangkat

1. Pastikan HP dan server berada di Wi-Fi/LAN yang sama.
2. Install APK dari artifact Actions.
3. Aplikasi otomatis memakai `http://192.168.1.21:8089`.
4. Jika IP server berubah, buka ikon **Pengaturan** di kanan atas, isi URL baru,
   lalu tekan **Simpan & Tes Koneksi**.

Server katalog harus listen di `0.0.0.0:8089` (bukan hanya `127.0.0.1`).
Aplikasi memakai HTTP lokal, sehingga Android mengizinkan cleartext traffic di manifest.

## Catatan keamanan

- Backend tidak memakai login/auth. Siapa pun yang bisa menjangkau port `8089` di LAN
  dapat menambah, mengubah, menghapus, dan mengunggah gambar produk.
- Jangan mengekspos port `8089` langsung ke internet tanpa auth/reverse proxy.
- Tidak ada login, PIN, atau pembatasan admin di aplikasi.

## Struktur penting

```text
lib/
  main.dart
  app.dart
  core/config/app_config.dart
  core/theme/app_colors.dart
  core/theme/app_theme.dart
  models/product.dart
  providers/product_provider.dart
  services/api_service.dart
  services/cache_service.dart
  services/search_service.dart
  screens/home_screen.dart
  screens/product_detail_screen.dart
  screens/product_form_screen.dart
  screens/settings_screen.dart
  widgets/product_card.dart
  widgets/product_image.dart
test/
  product_test.dart
  search_service_test.dart
android/app/build.gradle.kts
android/app/src/main/AndroidManifest.xml
.github/workflows/build-apk.yml
```

Scaffold Android yang belum ikut di-commit (Gradle wrapper, resource bawaan, `.metadata`)
dilengkapi otomatis oleh workflow di runner GitHub Actions melalui `flutter create`
tanpa menimpa manifest dan konfigurasi signing kustom.
