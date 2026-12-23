<div align="center">

# Warung Mama Fahri

**Aplikasi katalog produk Android untuk warung — cepat, offline-first, dan terhubung ke server lokal.**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Android](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)](https://www.android.com)
[![Build APK](https://github.com/chafis1221-oss/warung/actions/workflows/build-apk.yml/badge.svg)](https://github.com/chafis1221-oss/warung/actions/workflows/build-apk.yml)
[![Release](https://img.shields.io/github/v/release/chafis1221-oss/warung?display_name=tag)](https://github.com/chafis1221-oss/warung/releases)

</div>

---

## Ringkasan

Warung Mama Fahri adalah client Flutter Android untuk mengelola katalog produk warung.
Aplikasi terhubung ke backend katalog lokal, menyimpan salinan data di perangkat, dan tetap
menampilkan produk saat koneksi ke server sedang tidak tersedia.

Fokus aplikasi:

- Katalog produk yang cepat dibuka dan nyaman dipakai di HP.
- Pengelolaan produk dan kategori langsung dari aplikasi.
- Sinkronisasi otomatis dengan server katalog di jaringan lokal.
- Pengalaman offline-first: data tersimpan tetap bisa dibaca, perubahan dinonaktifkan saat offline.
- Tanpa login, tanpa panel admin terpisah, dan tanpa kalkulator.

| Item | Nilai |
|---|---|
| Package ID | `com.warungmamafahri.katalog` |
| Server default | `http://192.168.1.21:8089` |
| Cache lokal | Hive |
| Tema | Biru langit `#0EA5E9`, permukaan putih netral |
| Build | GitHub Actions, tanpa toolchain Flutter lokal |

## Fitur Utama

| Area | Kemampuan |
|---|---|
| Katalog | Grid produk dengan jumlah kolom 2 atau 3 (default 2), pencarian, filter kategori, dan urutan nama atau harga |
| Pencarian | Toleran terhadap typo ringan menggunakan Damerau-Levenshtein |
| Kategori | Pilih kategori dengan ketuk, kelola kategori dari halaman khusus, dan hapus kategori tanpa menghapus produk |
| Produk | Tambah, lihat detail, edit cepat dari kartu, hapus, dan unggah foto dari kamera atau galeri |
| Foto | Gambar diproses backend menjadi JPEG 300 × 300 |
| Offline | Produk dari cache tetap tampil; tombol perubahan dinonaktifkan saat tidak terhubung |
| Sinkronisasi | Saat mulai, kembali ke foreground, pull-to-refresh, dan setiap 60 detik |
| Startup | UI tampil lebih dahulu, cache dimuat setelahnya, produk dan kategori diambil paralel |
| Pengaturan | URL server, tes `/health`, reset ke default, hapus cache, dan jumlah produk per baris |

## Alur Data

```text
┌──────────────────────┐       HTTP / LAN       ┌──────────────────────┐
│  Aplikasi Flutter    │ ─────────────────────▶ │  Backend Katalog     │
│  Android             │ ◀───────────────────── │  Node.js + SQLite    │
└──────────┬───────────┘   produk & kategori    └──────────────────────┘
           │
           │ simpan / baca
           ▼
┌──────────────────────┐
│  Cache Hive lokal    │
│  produk + kategori   │
└──────────────────────┘
```

Saat aplikasi dibuka:

1. UI langsung ditampilkan tanpa menunggu seluruh inisialisasi selesai.
2. Hive dibuka secara asinkron dan cache produk dimuat.
3. Aplikasi memeriksa versi katalog ke server.
4. Jika versi berubah, produk dan kategori diambil secara paralel.
5. Data baru disimpan ke cache dan daftar produk diperbarui.

## Kontrak API

| Method | Endpoint | Kegunaan |
|---|---|---|
| `GET` | `/health` | Tes koneksi |
| `GET` | `/api/products/version` | Cek hash versi katalog |
| `GET` | `/api/products` | Ambil semua produk |
| `GET` | `/api/categories` | Ambil daftar kategori |
| `POST` | `/api/categories` | Tambah kategori `{nama}` |
| `DELETE` | `/api/categories/:nama` | Hapus kategori dan kosongkan kategori pada produk terkait |
| `POST` | `/api/products` | Tambah produk `{nama, harga, kategori}` |
| `PUT` | `/api/products/:id` | Ubah produk `{nama, harga, kategori}` |
| `DELETE` | `/api/products/:id` | Hapus produk |
| `POST` | `/api/products/:id/image` | Upload gambar multipart field `gambar` |
| `GET` | `/images/:filename` | Gambar produk |

Format error API: `{error, code, message}`. Kode yang ditangani aplikasi:

- `409` — nama produk atau kategori duplikat.
- `413` — file gambar terlalu besar.
- `429` — rate limit server.
- Error jaringan — aplikasi masuk mode offline dan memakai cache.

## Build dan Rilis

Workflow berada di `.github/workflows/build-apk.yml`. Setiap push ke `main` menjalankan:

1. `flutter analyze`
2. `flutter test`
3. Build release APK dengan versi patch berikutnya
4. Upload artifact APK
5. Membuat tag `vX.Y.Z` dan GitHub Release, lalu melampirkan APK

Versi berikutnya dihitung otomatis dari tag `v*` terakhir. Contoh: setelah `v1.0.1`, push
berikutnya ke `main` akan menjadi `v1.0.2`.

Workflow memakai cache Flutter SDK, Gradle, dan paket pub agar build berikutnya lebih cepat.

### Build manual

Buka tab **Actions** → workflow **Build APK** → **Run workflow**. Setelah selesai, unduh APK dari
bagian **Artifacts** dengan nama `warung-mama-fahri-apk-<run_number>`.

### Membuat release manual

Push ke `main` sudah otomatis membuat tag dan release. Jika perlu membuat tag manual:

```bash
git tag v1.0.2
git push origin v1.0.2
```

Workflow akan membuat atau memperbarui GitHub Release untuk tag tersebut dan melampirkan APK.
Nama versi APK mengikuti tag rilis, misalnya tag `v1.0.2` menghasilkan `versionName` `1.0.2`.
Release terbaru dapat dilihat di halaman [Releases](https://github.com/chafis1221-oss/warung/releases).

### Signing release

Release signing sudah disiapkan agar update APK berikutnya dapat menimpa instalasi lama tanpa
konflik tanda tangan. Workflow memakai secrets berikut di **Settings → Secrets and variables → Actions**:

| Secret | Keterangan |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | File `.jks` yang di-encode base64 |
| `ANDROID_KEYSTORE_PASSWORD` | Password keystore |
| `ANDROID_KEY_ALIAS` | Alias key |
| `ANDROID_KEY_PASSWORD` | Password key |

Workflow membuat `android/key.properties` dan `android/app/release.keystore` sementara saat build.
Kedua file tersebut tidak pernah di-commit. Untuk build lokal, salinan keystore dan
`android/key.properties` juga tersedia di mesin pengembang dan sudah masuk `.gitignore`.

Jika secrets belum diatur, workflow memakai debug signing. APK debug signing tidak dapat
menimpa APK release signing, jadi pastikan keystore yang sama dipakai untuk setiap rilis.
Versi `v1.0.0` yang terpasang dari build lama mungkin perlu di-uninstall satu kali jika
sebelumnya dibuat dengan debug signing.

### Ukuran APK

Workflow membangun **split APK** hanya untuk dua arsitektur yang dipakai perangkat nyata:

- `arm64-v8a` untuk HP 64-bit
- `armeabi-v7a` untuk HP 32-bit

`x86_64` tidak dibangun. Setiap rilis menghasilkan dua APK terpisah yang jauh lebih kecil
daripada universal APK 50 MB. Build lokal dengan konfigurasi yang sama:

```bash
flutter build apk --release --split-per-abi \
  --target-platform android-arm,android-arm64
```

Hasilnya ada di `build/app/outputs/flutter-apk/`:

- `app-arm64-v8a-release.apk`
- `app-armeabi-v7a-release.apk`

## Menjalankan di Perangkat

1. Pastikan HP dan server berada di Wi-Fi/LAN yang sama.
2. Install APK dari artifact Actions atau GitHub Release.
3. Aplikasi otomatis memakai `http://192.168.1.21:8089`.
4. Jika IP server berubah, buka ikon **Pengaturan**, isi URL baru, lalu tekan
   **Simpan dan tes koneksi**.

Server katalog harus listen di `0.0.0.0:8089`, bukan hanya `127.0.0.1`.
Aplikasi memakai HTTP lokal sehingga Android mengizinkan cleartext traffic di manifest.

## Keamanan dan Batasan

- Backend tidak memakai login atau autentikasi.
- Siapa pun yang dapat menjangkau port `8089` di LAN dapat menambah, mengubah, menghapus,
  dan mengunggah gambar produk.
- Jangan mengekspos port `8089` langsung ke internet tanpa auth atau reverse proxy.
- Tidak ada login, PIN, atau pembatasan admin di aplikasi.
- Aplikasi dirancang untuk jaringan lokal, bukan akses publik.

## Struktur Proyek

```text
lib/
  main.dart
  app.dart
  core/
    config/app_config.dart
    theme/app_colors.dart
    theme/app_theme.dart
  models/
    product.dart
  providers/
    product_provider.dart
  services/
    api_service.dart
    cache_service.dart
    search_service.dart
  screens/
    category_management_screen.dart
    home_screen.dart
    product_detail_screen.dart
    product_form_screen.dart
    settings_screen.dart
  utils/
    formatters.dart
  widgets/
    product_card.dart
    product_image.dart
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
