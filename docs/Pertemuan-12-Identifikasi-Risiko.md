# Pertemuan 12 — 01 · Identifikasi Risiko

Tugas: pilih **satu** risiko dari tiga kategori (izin perangkat, penyimpanan sensitif, log), lalu sebutkan **fitur**, **pemicu**, serta **data atau akses yang terpapar**.

Analisis ini dicek terhadap kode terbaru di branch `v1.0_dev` (commit `9f3d615`, setelah revisi UI redesign).

## Risiko yang dipilih: **Log**

> **Log aplikasi SodiScan membocorkan kebiasaan makan pengguna (barcode produk, nama makanan, dan waktunya) ke `adb logcat`, ke file log yang tidak terenkripsi, dan ke clipboard.**

Kenapa risiko ini dipilih dan bukan dua kategori lain:

| Kategori | Kondisi di SodiScan | Kesimpulan |
|---|---|---|
| Izin perangkat | Kamera, notifikasi, dan biometrik diminta saat fitur dipakai, dengan penanganan izin ditolak (Pertemuan 7). Kamera hanya membaca barcode dan tidak menyimpan gambar | Risiko rendah |
| Penyimpanan sensitif | Data konsumsi tersimpan di Hive tanpa enkripsi, tetapi hanya bisa dibaca dari sandbox aplikasi | Risiko sedang |
| **Log** | Log dicetak ke konsol **juga di build release**, disimpan ke Hive tanpa enkripsi, bisa disalin ke clipboard, dan isinya ternyata memuat data pengguna | **Risiko paling nyata, dipilih** |

Pada Pertemuan 10 dokumen menyebut *"Nama makanan dan isi body request tidak dicatat"*. Hasil pengecekan ulang kode menunjukkan klaim itu **tidak sepenuhnya benar** (lihat temuan L3 di bawah).

---

## 1. Fitur

**Sistem Log Aplikasi** (dibuat di Pertemuan 10):

| Komponen | File | Peran dalam risiko |
|---|---|---|
| `AppLog` | [core/logging/app_log.dart](../lib/core/logging/app_log.dart) | Setiap log dicetak dengan `debugPrint` (tetap aktif di **release**) dan ditulis ke store. Level minimum di release `INFO`, jadi semua log `INFO` ikut tercatat |
| `HiveLogStore` | [data/datasources/local/hive_log_store.dart](../lib/data/datasources/local/hive_log_store.dart) | Menyimpan hingga 500 baris log ke Hive box `app_logs` **tanpa enkripsi**. Log tetap ada setelah aplikasi ditutup |
| `LoggingHttpClient` | [data/services/logging_http_client.dart](../lib/data/services/logging_http_client.dart) | Mencatat **URL lengkap** setiap request |
| Layar Log Aplikasi | [presentation/screens/logs/log_screen.dart:51-52](../lib/presentation/screens/logs/log_screen.dart) | Tombol **Salin** menyalin semua log ke clipboard sistem |

Fitur yang **mengisi** log dengan data pengguna: Cari/Scan Produk, Sinkronisasi Server, dan Hapus Konsumsi.

## 2. Pemicu

| # | Aksi pengguna (pemicu) | Kode yang menulis log | Contoh baris log |
|---|---|---|---|
| L1 | Scan atau ketik barcode di **Cari Produk** | [product_lookup_notifier.dart:33](../lib/presentation/providers/product_lookup_notifier.dart) dan `:36` | `[INFO] Produk: Cari barcode 089686010947` |
| L2 | Request ke Open Food Facts setelah scan | [logging_http_client.dart:18-25](../lib/data/services/logging_http_client.dart), URL dibentuk di [open_food_facts_remote_data_source.dart:17](../lib/data/datasources/remote/open_food_facts_remote_data_source.dart) | `[INFO] HTTP: GET https://world.openfoodfacts.org/api/v2/product/089686010947.json?fields=... -> 200 (402 ms)` |
| L3 | **Kirim ke Server** saat sebagian catatan gagal terkirim | [server_sync_notifier.dart:83](../lib/presentation/providers/server_sync_notifier.dart) mencatat `message` dari `uploadMessage()` (`:59-61`), yang berisi **nama makanan** | `[INFO] Sinkronisasi: upload selesai: 2 dari 3 catatan dikirim. 1 gagal (Indomie Goreng).` |
| L4 | Simpan, hapus, atau upload catatan konsumsi | [add_consumption_notifier.dart:118](../lib/presentation/providers/add_consumption_notifier.dart), `LoggingHttpClient` untuk `PUT/DELETE /api/consumptions/<id>` | `[INFO] HTTP: PUT http://192.168.1.10:8080/api/consumptions/abc -> 200 (35 ms)` |
| L5 | Aplikasi dibuka | [main.dart:32](../lib/main.dart) | `[INFO] App: SodiScan dimulai (... API: http://192.168.1.10:8080)` |
| L6 | Menekan **Salin** di layar Log Aplikasi | [log_screen.dart:51-52](../lib/presentation/screens/logs/log_screen.dart) | Seluruh log yang terlihat masuk ke clipboard |

Tidak ada pemicu khusus: risiko ini muncul dari **pemakaian normal** aplikasi.

## 3. Data atau akses yang terpapar

### Data

| Data | Asal | Kenapa sensitif |
|---|---|---|
| **Barcode produk** yang dicari + waktunya | L1, L2 | Barcode bisa diubah menjadi nama produk lewat Open Food Facts. Dengan cap waktu, orang lain bisa menyusun **pola makan harian** pengguna |
| **Nama makanan** | L3 | Langsung menunjukkan apa yang dimakan |
| Pola pemakaian (jam buka aplikasi, layar yang dibuka) | `Lifecycle`, `Navigasi` | Menunjukkan rutinitas pengguna |
| ID catatan konsumsi | L4 | Bisa dipakai untuk mencocokkan data di server |
| Alamat server sinkronisasi (IP lokal / host) | L4, L5 | Membuka informasi infrastruktur. Server memakai HTTP tanpa autentikasi, jadi siapa pun yang tahu alamatnya bisa membaca atau menghapus data |

Pengguna SodiScan adalah orang yang membatasi natrium, misalnya penderita hipertensi. Kebiasaan makan mereka adalah **data yang berkaitan dengan kondisi kesehatan**, jadi kebocorannya lebih serius daripada log biasa.

### Akses (jalur kebocoran)

| Jalur | Siapa yang bisa membaca | Catatan |
|---|---|---|
| `adb logcat -s flutter` | Siapa pun yang memegang HP dengan **USB debugging** aktif, atau aplikasi dengan izin `READ_LOGS` (aplikasi sistem / root) | `debugPrint` tidak dimatikan di release (`app_log.dart:15`) |
| File Hive `app_logs.hive` di folder data aplikasi | HP yang di-root, atau lewat **backup Android** | `AndroidManifest.xml` tidak mengatur `android:allowBackup`, jadi nilainya bawaan `true` dan folder data aplikasi (termasuk log dan data konsumsi) ikut di-backup |
| Clipboard | Aplikasi lain yang membaca clipboard (Android 9 ke bawah tanpa batasan; Android 10+ saat aplikasi itu di depan atau menjadi keyboard) | Log yang disalin biasanya ditempel di chat/email ke pengembang, sehingga data berpindah ke pihak ketiga |
| **Melewati Kunci Aplikasi** | Semua jalur di atas | Kunci biometrik (Pertemuan 7) hanya melindungi tampilan aplikasi. Logcat, backup, dan clipboard tidak melewati kunci itu |

---

## 4. Penilaian risiko

| Aspek | Nilai | Alasan |
|---|---|---|
| Kemungkinan | Sedang | Butuh akses fisik + USB debugging, root, backup, atau pengguna menekan Salin. Semuanya sering terjadi di HP penguji dan pengembang |
| Dampak | Sedang–Tinggi | Data kebiasaan makan terkait kesehatan, ditambah alamat server tanpa autentikasi |
| **Tingkat risiko** | **Sedang–Tinggi** | Perlu dimitigasi sebelum rilis Play Store |

## 5. Mitigasi yang diterapkan

| # | Mitigasi | File | Menutup |
|---|---|---|---|
| 1 | Barcode disamarkan: `089686010947` → `********0947` (panjang tetap terlihat, produk tidak bisa ditebak) | [log_redaction.dart](../lib/core/logging/log_redaction.dart) `maskBarcode`, [product_lookup_notifier.dart](../lib/presentation/providers/product_lookup_notifier.dart) | L1 |
| 2 | URL request dicatat tanpa query string dan user info. Barcode dan ID di path diganti `<barcode>` / `<id>` | `redactUrl`, [logging_http_client.dart](../lib/data/services/logging_http_client.dart) | L2, L4 |
| 2b | Semua URL di **pesan dan error** (misalnya `ClientException ... uri=...`) disamarkan otomatis oleh `AppLog`, jadi log baru pun aman secara bawaan | `redactText`, [app_log.dart](../lib/core/logging/app_log.dart) | L2, L4 |
| 3 | Log sinkronisasi hanya berisi angka (`upload: 1/2 terkirim, 1 gagal, ...`). Pesan dengan nama makanan tetap tampil di layar, tetapi tidak dicatat | `uploadLogSummary` / `restoreLogSummary`, [server_sync_notifier.dart](../lib/presentation/providers/server_sync_notifier.dart) | L3 |
| 4 | Log startup mencatat alamat server lewat `redactUrl` (scheme, host, port saja) | [main.dart](../lib/main.dart) | L5 |
| 5 | Build **release tidak mencetak log ke konsol**, jadi log tidak muncul di `adb logcat`. Log tetap tersimpan di **Pengaturan → Log Aplikasi**. Mode debug tetap mencetak ke konsol | `defaultLogPrinter`, [app_log.dart](../lib/core/logging/app_log.dart) | logcat |
| 6 | `android:allowBackup="false"`, `fullBackupContent="false"`, dan `dataExtractionRules` yang mengecualikan semua data (Android 12+, termasuk transfer antar-perangkat) | [AndroidManifest.xml](../android/app/src/main/AndroidManifest.xml), [data_extraction_rules.xml](../android/app/src/main/res/xml/data_extraction_rules.xml) | backup |
| 7 | Dialog peringatan sebelum log disalin ke clipboard. Isi yang disalin sudah tersamar karena log disimpan dalam bentuk tersamar | [log_screen.dart](../lib/presentation/screens/logs/log_screen.dart) | L6 |

Tidak diterapkan: enkripsi box `app_logs`. Setelah mitigasi 1–4 log tidak lagi berisi data sensitif, dan enkripsi butuh dependency baru untuk menyimpan kunci di Android Keystore.

Efek samping yang disengaja:
- Penelusuran masalah di APK release dilakukan lewat **Pengaturan → Log Aplikasi → Salin**, bukan `adb logcat`.
- Data tidak ikut backup Google saat ganti HP. Pindahkan data lewat **Kirim ke Server** lalu **Ambil ke HP**.

### Contoh log sebelum dan sesudah

```text
Sebelum: [INFO] Produk: Cari barcode 089686010947
Sesudah: [INFO] Produk: Cari barcode ********0947

Sebelum: [INFO] HTTP: GET https://world.openfoodfacts.org/api/v2/product/089686010947.json?fields=... -> 200 (402 ms)
Sesudah: [INFO] HTTP: GET https://world.openfoodfacts.org/api/v2/product/<barcode>.json -> 200 (402 ms)

Sebelum: [INFO] Sinkronisasi: upload selesai: 1 dari 2 catatan dikirim. 1 gagal (Sosis). ...
Sesudah: [INFO] Sinkronisasi: upload: 1/2 terkirim, 1 gagal, 0 dihapus, 0 hapus gagal
         [INFO] Sinkronisasi: upload selesai
```

### Test

[test/p12/log_privacy_test.dart](../test/p12/log_privacy_test.dart) (12 test) memastikan barcode lengkap, ID catatan, query string, dan nama makanan tidak pernah masuk ke log, konsol release tidak dipakai, dan backup dimatikan. [log_screen_test.dart](../test/presentation/screens/logs/log_screen_test.dart) diperbarui untuk dialog peringatan Salin (lanjut dan batal).

Total `flutter test`: **341 lulus**, 10 dilewati (test screenshot). `flutter analyze`: tidak ada masalah. Output: [test-output.txt](screenshots/pertemuan12/test-output.txt)

## Cara Cek (Reviewer)

```powershell
flutter test test/p12/log_privacy_test.dart
```

```powershell
flutter build apk --release
```

```powershell
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

```powershell
adb logcat -s flutter
```

1. Di aplikasi, buka **Cari Produk** dan ketik barcode `089686010947`. Logcat tidak lagi menampilkan baris `[SodiScan]`.
2. Buka **Pengaturan → Log Aplikasi**: barcode tampil sebagai `********0947` dan URL Open Food Facts sebagai `.../product/<barcode>.json`.
3. Tekan **Salin**: muncul dialog peringatan sebelum log masuk ke clipboard.
4. Cek backup dimatikan:
   ```powershell
   adb shell dumpsys package com.sodiscan.sodiscan | Select-String "ALLOW_BACKUP"
   ```
   `ALLOW_BACKUP` tidak lagi muncul di daftar flags.
