# Dokumentasi Redesign UI SodiScan

Perbandingan tampilan SodiScan **sebelum** dan **sesudah** redesign UI (27 Nov 2026).

- **Sebelum** (`before/`): commit `db34dbb`, tampilan terakhir sebelum redesign, sudah termasuk fitur Catat Cepat dan target natrium harian.
- **Sesudah** (`after/`): redesign dengan identitas warna navy.

- **v2** (`v2/`): desain dari Figma ("SodiScan Redesign"), yang sekarang dipakai di kode. Lihat [bagian v2](#v2-desain-figma).

Semua versi dirender dengan data, ukuran layar HP (390×844), dan font (Roboto) yang sama, jadi bisa dibandingkan langsung.

## Perbandingan

| Layar | Sebelum | Sesudah |
|---|---|---|
| Beranda (status Aman + Catat Cepat) | ![](before/01_home_safe.png) | ![](after/01_home_safe.png) |
| Beranda (status Bahaya) | ![](before/02_home_danger.png) | ![](after/02_home_danger.png) |
| Beranda kosong | ![](before/03_home_empty.png) | ![](after/03_home_empty.png) |
| Riwayat Konsumsi | ![](before/04_history.png) | ![](after/04_history.png) |
| Input Manual | ![](before/05_manual_entry.png) | ![](after/05_manual_entry.png) |
| Info produk (hasil scan) | ![](before/06_product_lookup_success.png) | ![](after/06_product_lookup_success.png) |
| Pengaturan | ![](before/07_settings.png) | ![](after/07_settings.png) |
| Layar kunci | ![](before/08_lock_screen.png) | ![](after/08_lock_screen.png) |
| Beranda teks 200% | ![](before/10_home_large_text.png) | ![](after/10_home_large_text.png) |

## Ringkasan perubahan

### Warna (`lib/core/theme/app_theme.dart` → `AppColors`)

| Peran | Sebelum | Sesudah |
|---|---|---|
| Utama | Navy `#1B3A5C` | Navy `#1B3A5C` (tetap) |
| Kartu ringkasan / layar kunci | Navy polos | Gradasi biru `#2563EB` → navy `#1B3A5C` → `#0F2440` |
| Aksen | – | Biru muda `#DBEAFE`, aqua `#7DD3FC` |
| Latar halaman | `#F3F6F9` | `#F4F7FB` |
| Status Aman / Mendekati Batas / Bahaya | `#2E7D32` / `#BF360C` / `#C62828` | `#15803D` / `#C2410C` / `#DC2626` (+ versi terang di atas latar gelap) |

Warna utama sengaja tetap biru/navy. Hijau, oranye, dan merah hanya dipakai untuk status risiko, supaya status tidak tertukar dengan warna aplikasi. Teal sempat dicoba tetapi tidak dipakai karena terlalu mirip dengan hijau "Aman".

### Komponen
- **Tema**: tipografi lebih tegas (judul tebal), sudut membulat 12–24 px, border input lebih tipis dengan warna fokus, kartu putih dengan garis tipis, snackbar dan dialog membulat.
- **Beranda**: logo di AppBar, tombol header bulat, kartu ringkasan bergradasi dengan persentase konsumsi, daftar konsumsi dalam satu kartu dengan badge jumlah item.
- **Item konsumsi**: ikon di kotak lembut, jumlah natrium sebagai label.
- **Badge status**: latar warna lembut dan ikon (✓ / ! / ⚠).
- **Riwayat**: progress bar mini per hari.
- **Pengaturan**: dikelompokkan ("Target & Peringatan", "Keamanan & Lainnya"), dengan ikon berwarna.
- **Info produk**: ikon produk, nilai gizi dalam panel abu-abu, natrium per saji ditonjolkan.
- **Input Manual**: teks petunjuk dalam kotak info.
- **Tampilan kosong/error**: ikon dalam lingkaran berwarna.
- Widget bersama baru: `lib/presentation/widgets/section_card.dart` (`SectionHeader`, `GroupedCard`, `CountPill`, `IconBadge`).

Semua teks, `Key`, dan label aksesibilitas tidak berubah, jadi seluruh test (294) tetap lolos.

## v2: desain Figma

Desain dari prototipe Figma Make "SodiScan Redesign" diterapkan ke layar Flutter yang sudah ada. Alur dan fitur aplikasi tidak berubah.

| Layar | Sesudah (navy v1) | v2 (Figma) |
|---|---|---|
| Beranda (status Aman + Catat Cepat) | ![](after/01_home_safe.png) | ![](v2/01_home_safe.png) |
| Beranda (status Bahaya) | ![](after/02_home_danger.png) | ![](v2/02_home_danger.png) |
| Beranda kosong | ![](after/03_home_empty.png) | ![](v2/03_home_empty.png) |
| Riwayat Konsumsi | ![](after/04_history.png) | ![](v2/04_history.png) |
| Input Manual | ![](after/05_manual_entry.png) | ![](v2/05_manual_entry.png) |
| Info produk (hasil scan) | ![](after/06_product_lookup_success.png) | ![](v2/06_product_lookup_success.png) |
| Pengaturan | ![](after/07_settings.png) | ![](v2/07_settings.png) |
| Layar kunci | ![](after/08_lock_screen.png) | ![](v2/08_lock_screen.png) |
| Beranda teks 200% | ![](after/10_home_large_text.png) | ![](v2/10_home_large_text.png) |
| Halaman Catat Cepat (baru) | – | ![](v2/11_quick_foods.png) |

### Warna v2

Navy lebih gelap dan netral: `navy900 #0D1F3F` (utama), `navy800 #142B52`, `navy700 #1F3D6E`, `navy50 #EEF2F8` (latar lembut), kanvas `#F5F7FA`, garis `#E5E9F0`. Status: Aman `#1FA463`, Mendekati Batas `#EE8A2A`, Bahaya `#E04646`. Teksnya memakai versi lebih gelap agar kontras tetap cukup.

### Perubahan per layar
- **Beranda**: header berisi logo baru (kristal garam dalam sudut pemindai), nama aplikasi, dan tanggal. Kartu ringkasan memakai angka besar. Ada kotak saran saat status Mendekati Batas atau Bahaya. Catat Cepat berupa kartu yang bisa digeser. Bottom nav mengambang berisi Beranda, Riwayat, dan tombol pindai bulat.
- **Riwayat**: grafik batang per minggu kalender (Minggu–Sabtu) dengan panah ‹ › untuk pindah minggu. Panah sebelumnya hanya aktif jika ada catatan lebih lama, dan panah berikutnya nonaktif di minggu berjalan. Grafik menampilkan rata-rata hari yang tercatat, "dalam batas X dari N hari" (di minggu berjalan, N = hari yang sudah lewat), dan garis target. Hari tanpa catatan tampil sebagai batang kosong, hari yang belum lewat tampil samar. Ketuk batang untuk menggulir ke kartu harinya.
- **Input Manual**: label di atas kolom, chip jumlah cepat (150–1000 mg), dan footer menempel berisi "Total hari ini menjadi …" serta tombol Simpan.
- **Cari Produk**: kolom pencarian menempel di atas, kartu produk dengan label kepadatan natrium (tinggi/sedang/rendah), stepper porsi dengan chip 0,5–2, dan kartu navy berisi perkiraan natrium serta total hari ini setelah dicatat.
- **Kamera**: layar gelap, bingkai bersudut dengan garis pindai bergerak, dan lembar putih "Ketik Barcode".
- **Pengaturan**: kartu target dengan batang ambang Aman, Mendekati, dan Bahaya. Target diubah lewat bottom sheet dengan tombol −/+ dan preset 1500/2000/2300.
- **Sinkronisasi**: kartu status server (Terhubung, Menghubungkan, Tidak terhubung) dan daftar catatan dalam satu kartu.
- **Log**: badge level, teks monospace, dan tombol "Salin".
- **Layar kunci**: latar navy gelap dengan lingkaran tipis, pesan error berupa pil merah.
- **Hapus konsumsi**: catatan langsung terhapus, lalu snackbar menampilkan tombol **Urungkan** selama 5 detik.

### Fitur dari desain yang ikut ditambahkan
- **Jam konsumsi**: kolom "Waktu" di Input Manual dan hasil pindai. Bawaannya jam sekarang, dan bisa diubah ke jam lebih awal hari ini untuk makanan yang lupa dicatat. Jam yang melewati waktu sekarang ditolak.
- **Catat Cepat manual dengan saran**: makanan masuk Catat Cepat hanya jika pengguna menyimpannya, lewat toggle "Simpan ke Catat Cepat" di Input Manual atau hasil pindai. Jika sebuah makanan dicatat minimal 3 kali dalam 14 hari tetapi belum disimpan, Beranda menampilkan saran dengan pilihan **Simpan** atau **Nanti saja**. "Nanti saja" menyembunyikan saran untuk makanan itu seterusnya. Daftar dan saran yang ditolak disimpan di Hive (box `quick_foods`).
- **Halaman Lihat semua**: cari makanan, catat dengan satu tombol, hapus dari daftar (bisa diurungkan), dan bagian "Sering Anda Catat" untuk saran.
- **Urungkan setelah hapus**: catatan dipulihkan dengan id yang sama sehingga tombstone sinkronisasi ikut terhapus dan catatan tidak dobel di server.

Perubahan perilaku: sebelumnya Catat Cepat terisi otomatis dari makanan yang paling sering dicatat. Sekarang isinya hanya makanan yang disimpan pengguna.

### Yang tidak diambil dari desain
- Layar Detail per catatan. Ubah dan hapus tetap lewat ikon di baris.
- Tombol "Kunci sekarang". Kunci aplikasi sudah aktif otomatis setiap app dibuka atau kembali dari latar belakang.
- Mengubah jam pada catatan yang sudah tersimpan (Edit). Jam hanya bisa diatur saat mencatat.
- Font Manrope. Aplikasi masih memakai font bawaan.

### Penyesuaian test
Semua `Key`, teks yang diuji, dan label aksesibilitas tetap sama. Ada tiga penyesuaian test karena perubahan tata letak:
- `delete_consumption_test` / `edit_consumption_test`: angka total sekarang `Text.rich` (angka besar dan "mg" kecil), jadi test membaca `textSpan.toPlainText()`. Teksnya tetap `'750 mg / 2000 mg'`.
- `delete_consumption_test`: menggulir ke tombol hapus dulu (`ensureVisible`), karena kotak saran membuat daftar lebih panjang di layar test 800×600.
- `history_screen_test`: memakai ukuran HP 390×844, karena grafik mingguan berada di atas kartu harian.

Untuk fitur tambahan:
- `delete_consumption_test` dan `action_feedback_test` sekarang menguji hapus langsung dan Urungkan, menggantikan bottom sheet konfirmasi.
- Test Catat Cepat (fitur #17) di `p11_new_features_test` memakai daftar yang disimpan pengguna.
- Test baru ada di `test/p12/p12_quick_foods_time_undo_test.dart`: saran (ambang 3× dalam 14 hari, ditolak, sudah disimpan), penyimpanan Hive, jam konsumsi, Urungkan, toggle di Input Manual dan hasil pindai, serta halaman Lihat semua.

## Membuat ulang screenshot

Screenshot dirender oleh `test/screenshots/ui_shots_test.dart`. Test ini dilewati saat `flutter test` biasa dan hanya jalan kalau variabel `UI_SHOTS` diisi dan memakai `--update-goldens`.

**Tampilan saat ini** (misalnya setelah perubahan UI berikutnya, simpan ke folder baru):

```powershell
$env:UI_SHOTS = 'after'; flutter test test/screenshots --update-goldens; Remove-Item Env:UI_SHOTS
```

Ganti `'after'` dengan nama folder lain (misalnya `'v2'`) supaya hasil lama tidak tertimpa.

**Tampilan dari commit lama** (misalnya untuk merender ulang `before/`):

```powershell
git worktree add --detach ..\sodiscan-before db34dbb
Copy-Item test\screenshots ..\sodiscan-before\test\ -Recurse
cd ..\sodiscan-before; flutter pub get
$env:UI_SHOTS = 'before'; flutter test test/screenshots --update-goldens; Remove-Item Env:UI_SHOTS
Copy-Item docs\screenshots\ui-redesign\before\*.png "..\SodiScan\docs\screenshots\ui-redesign\before\"
cd ..\SodiScan; git worktree remove --force ..\sodiscan-before
```

Catatan: screenshot dirender lewat test (bukan dari HP), jadi bayangan kartu terlihat lebih tajam daripada aslinya.
