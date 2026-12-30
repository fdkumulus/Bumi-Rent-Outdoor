# Bumi Rent Outdoor

Aplikasi mobile **sewa alat camping** dengan tiga peran pengguna: **penyewa**, **staff**, dan **admin**.
Dibangun dengan **Flutter** dan **Supabase** (PostgreSQL, Auth, Storage, Realtime). Seluruh aturan bisnis
penting (stok, status sewa, DP, refund, denda) dijalankan di sisi database, sehingga aplikasi
hanya menampilkan dan memanggilnya.

---

## Daftar Isi

1. [Fitur](#fitur)
2. [Teknologi](#teknologi)
3. [Arsitektur Singkat](#arsitektur-singkat)
4. [Struktur Proyek](#struktur-proyek)
5. [Database](#database)
6. [Alur Status Penyewaan](#alur-status-penyewaan)
7. [Aturan Bisnis](#aturan-bisnis)
8. [Cara Menjalankan](#cara-menjalankan)
9. [Alur Uji Coba](#alur-uji-coba)
10. [Keamanan](#keamanan)
11. [Batasan dan Rencana Pengembangan](#batasan-dan-rencana-pengembangan)

---

## Fitur

### Penyewa
- Daftar akun (nama, Gmail, password, no HP, alamat, usia, foto KTP) dan login. Hanya email `@gmail.com` yang diterima.
- Lupa password dengan kode 6 digit yang dikirim ke Gmail.
- Katalog alat dengan foto, harga, rating, dan **stok real-time**; stok bisa dicek per tanggal sewa.
- Rincian barang: foto geser, deskripsi, ulasan penyewa lain.
- Keranjang, pilih tanggal sewa, estimasi total biaya dan DP 20%.
- Pembayaran DP lewat QRIS dengan hitung mundur batas bayar. Setelah DP dikonfirmasi, tampil **kode booking**.
- Riwayat pesanan (berlangsung dan selesai), batal sewa, ajukan tambah hari, beri rating dan masukan.
- Profil: ubah biodata, unggah atau ganti foto KTP dan lihat status verifikasinya.
- Notifikasi (KTP ditolak, DP diterima, refund selesai, dan lainnya) serta halaman info toko dan aturan sewa.

### Staff
- Beranda ringkasan pekerjaan (siap ambil, terlambat, menunggu DP, verifikasi KTP, refund, perpanjangan).
- Cari penyewaan dengan **kode booking**; lihat data penyewa, rincian barang, dan total biaya.
- Konfirmasi DP, serahkan barang (pelunasan tunai, KTP asli ditahan), terima pengembalian (periksa barang baik, rusak, atau hilang; catat denda).
- Verifikasi KTP penyewa (setujui, atau tolak dengan alasan sehingga penyewa mendapat alert), kelola daftar hitam (blacklist).
- Proses refund DP dengan foto bukti transfer; putuskan pengajuan perpanjangan sewa.
- Kelola barang dan stok (tambah, ubah, hapus, banyak foto), tandai barang yang sudah dibersihkan siap disewa lagi.
- Lapor barang rusak dengan foto bukti (jumlah dibatasi sesuai stok yang tersedia).
- Lihat siapa sedang menyewa apa saat ini.

### Admin
Semua fitur staff, ditambah:
- Laporan pendapatan per hari, minggu, bulan, dan tahun (sudah dikurangi refund).
- Jejak aktivitas staff (siapa mengubah apa dan kapan).
- Aktifkan atau nonaktifkan akun staff.
- Ubah harga barang (staff tidak bisa).
- Tinjau laporan kerusakan: setujui dan tarik barang (stok langsung berkurang), tolak, lalu kembalikan ke stok setelah diperbaiki.

---

## Teknologi

| Bagian | Teknologi |
|---|---|
| Aplikasi | Flutter (Dart 3), Material 3 |
| Backend | Supabase: PostgreSQL, Auth, Storage, Realtime |
| Paket Flutter | `supabase_flutter`, `image_picker` |
| Keamanan data | Row Level Security (RLS) dan kebijakan Storage per peran |

---

## Arsitektur Singkat

```
Flutter (halaman) -> layanan -> Supabase
                                 |- Auth      : login, daftar, reset password
                                 |- PostgreSQL: tabel + fungsi + trigger + RLS
                                 |- Storage   : foto KTP, barang, bukti
                                 '- Realtime  : stok katalog otomatis berubah
```

- **Halaman** hanya mengurus tampilan.
- **Layanan** (`lib/layanan`) satu-satunya tempat yang berbicara dengan Supabase.
- **Database** memegang aturan: perubahan penting dipanggil lewat fungsi (RPC) seperti `buat_sewa`,
  `konfirmasi_dp`, `proses_pengembalian`, sehingga aturan tidak bisa dilewati dari aplikasi.
- Setelah login, `pengarah_peran.dart` mengarahkan akun ke dashboard yang sesuai peran.

---

## Struktur Proyek

```
flutter_bumirent_outdoor/
├── assets/images/logo_bumi.jpg
├── database/                       (file SQL, lihat bagian Database)
└── lib/
    ├── main.dart
    ├── pengaturan/
    ├── model/
    ├── layanan/
    ├── komponen/
    └── halaman/
        ├── masuk/
        ├── penyewa/
        ├── staf/
        └── admin/
```

### `lib/` (titik awal)

| File | Fungsi |
|---|---|
| `main.dart` | Titik awal aplikasi: menyambungkan ke Supabase lalu membuka halaman pertama. |

### `lib/pengaturan/`

| File | Fungsi |
|---|---|
| `konstanta.dart` | Alamat dan kunci Supabase, lama splash, warna tema, lokasi logo. **Wajib diisi sebelum dijalankan.** |
| `alat_bantu.dart` | Format rupiah dan tanggal, pembaca nilai dari database, pesan error berbahasa Indonesia. |

### `lib/model/`

| File | Fungsi |
|---|---|
| `model.dart` | Data akun yang sedang login (nama, peran) serta filter yang dipakai di dashboard staff. |
| `sesi_penyewa.dart` | Angka lencana di menu penyewa (isi keranjang dan notifikasi belum dibaca). |

### `lib/layanan/`

| File | Fungsi |
|---|---|
| `klien_supabase.dart` | Jalan pintas ke klien Supabase. |
| `layanan_auth.dart` | Login, daftar, reset password dengan kode, keluar, dan pemeriksaan akun aktif. |
| `layanan_data.dart` | Semua data dan perintah untuk staff dan admin. |
| `layanan_penyewa.dart` | Semua data dan perintah untuk penyewa. |
| `layanan_berkas.dart` | Memilih foto dari kamera atau galeri dan mengunggahnya ke Storage. |

### `lib/komponen/`

| File | Fungsi |
|---|---|
| `logo.dart` | Logo Bumi dalam lingkaran putih. |
| `animasi.dart` | Efek isi muncul bertahap, angka berhitung naik, dan ukuran header yang disamakan dengan animasi login. |
| `umum.dart` | Kotak, kolom isian, label status, tampilan kosong dan gagal, pemuat data, penghitung jumlah. |
| `dialog.dart` | Dialog Ya/Batal, dialog isian teks, dan penampil foto layar penuh. |
| `bintang.dart` | Menampilkan dan memilih rating bintang. |

### `lib/halaman/masuk/`

| File | Fungsi |
|---|---|
| `gerbang_auth.dart` | Penjaga pintu: login atau dashboard, tergantung sesi. |
| `halaman_login.dart` | Login dengan animasi pembuka dan peralihan halus ke dashboard. |
| `halaman_daftar.dart` | Pendaftaran penyewa baru beserta foto KTP. |
| `lupa_password.dart` | Reset password dengan kode 6 digit dari Gmail. |
| `pengarah_peran.dart` | Mengarahkan penyewa ke dashboard penyewa dan staff/admin ke dashboard staff. |

### `lib/halaman/penyewa/`

| File | Fungsi |
|---|---|
| `kerangka_penyewa.dart` | Rangka dashboard penyewa dengan navigasi bawah (5 tab). |
| `beranda_penyewa.dart` | Sapaan, status verifikasi KTP, notifikasi baru, pesanan aktif. |
| `katalog_penyewa.dart` | Daftar alat, stok real-time, pencarian, kategori, pilih tanggal. |
| `detail_barang.dart` | Rincian barang dan tombol tambah ke keranjang. |
| `keranjang_penyewa.dart` | Atur barang dan tanggal, estimasi biaya, konfirmasi sewa. |
| `pembayaran_dp.dart` | QRIS DP, hitung mundur, dan kode booking setelah DP diterima. |
| `riwayat_penyewa.dart` | Daftar pesanan dengan tombol aksi sesuai status. |
| `detail_sewa_penyewa.dart` | Rincian lengkap satu pesanan (barang, biaya, pembayaran, perpanjangan, refund). |
| `form_ulasan.dart` | Memberi rating dan masukan setelah sewa selesai. |
| `profil_penyewa.dart` | Biodata, KTP dan status verifikasi, notifikasi, keluar. |
| `notifikasi_penyewa.dart` | Daftar pemberitahuan untuk penyewa. |
| `info_toko.dart` | Alamat, jam buka, tata cara dan aturan penyewaan. |
| `aksi_sewa.dart` | Dialog bersama: batalkan sewa dan ajukan tambah hari. |

### `lib/halaman/staf/`

| File | Fungsi |
|---|---|
| `kerangka_staf.dart` | Rangka dashboard staff dengan navigasi bawah (5 tab). |
| `beranda_staf.dart` | Ringkasan pekerjaan yang perlu ditangani. |
| `dialog_kode_booking.dart` | Kotak ketik kode booking lalu membuka data sewanya. |
| `transaksi.dart` | Daftar penyewaan yang bisa disaring menurut status. |
| `detail_sewa.dart` | Rincian satu penyewaan, ringkasan total biaya, dan aksi staff. |
| `form_pengembalian.dart` | Memeriksa barang kembali (baik, rusak, hilang) dan mencatat denda. |
| `antrean.dart` | Verifikasi KTP, proses refund, dan pengajuan perpanjangan. |
| `stok.dart` | Daftar barang dan stok; menandai barang bersih siap disewa. |
| `form_barang.dart` | Tambah, ubah, hapus barang dan kelola foto (harga wajib lebih dari 0). |
| `laporan_kerusakan.dart` | Staff melapor; admin meninjau, menarik barang, lalu mengembalikan ke stok. |
| `sedang_disewa.dart` | Siapa menyewa apa saat ini; yang terlambat di atas. |
| `lainnya.dart` | Menu tambahan, menu khusus admin, dan tombol keluar. |

### `lib/halaman/admin/`

| File | Fungsi |
|---|---|
| `laporan_pendapatan.dart` | Laporan pemasukan per hari, minggu, bulan, tahun. |
| `aktivitas_staf.dart` | Jejak siapa mengubah apa dan kapan. |
| `kelola_staf.dart` | Mengaktifkan atau menonaktifkan akun staff. |

---

## Database

Skrip SQL dijalankan **berurutan** di Supabase SQL Editor (simpan di folder `database/`).

| File | Isi |
|---|---|
| `00_hapus_tabel_lama.sql` | Opsional: menghapus tabel lama berbahasa Inggris (hanya jika pernah dipakai). |
| `01_tabel.sql` | Membuat tipe enum dan **21 tabel**. Menghapus tabel baru jika sudah ada, jangan diulang setelah ada data asli. |
| `02_fungsi_dan_trigger.sql` | Fungsi bisnis (RPC) dan trigger otomatis. |
| `03_keamanan_rls.sql` | RLS per peran, bucket Storage dan kebijakannya, view, izin fungsi, Realtime. |
| `04_laporan_dan_data_awal.sql` | Fungsi laporan pendapatan, pengaturan angka, data contoh toko dan barang. |
| `05_akun_contoh.sql` | Akun contoh admin, staff, dan penyewa (**ganti email dan password sebelum dipakai sungguhan**). |
| `06_kerusakan_dan_harga.sql` | Harga wajib lebih dari 0 dan alur baru laporan kerusakan. |

### Tabel (21)

| Kelompok | Tabel |
|---|---|
| Akun | `pengguna`, `profil_penyewa` |
| Katalog | `kategori`, `barang`, `foto_barang` |
| Keranjang | `keranjang`, `keranjang_item` |
| Transaksi | `sewa`, `sewa_item`, `pembayaran`, `pengembalian_dana`, `perpanjangan_sewa`, `denda` |
| Pengawasan dan interaksi | `pelanggaran`, `laporan_kerusakan`, `ulasan`, `notifikasi`, `log_aktivitas` |
| Informasi toko | `info_toko`, `aturan_sewa`, `pengaturan` |

### Fungsi utama (RPC)

`cek_stok`, `buat_sewa`, `konfirmasi_dp`, `batalkan_sewa`, `cari_booking`, `proses_ambil`,
`ajukan_perpanjangan`, `putuskan_perpanjangan`, `proses_pengembalian`, `selesaikan_pengembalian_dana`,
`tandai_siap_disewa`, `verifikasi_penyewa`, `atur_blacklist`, `kedaluwarsakan_sewa`,
`laporan_pendapatan`, `laporan_barang_terlaris`, `maks_lapor_rusak`, `tinjau_laporan_kerusakan`,
`selesaikan_perbaikan`.

### Trigger penting

- Akun baru di Supabase Auth otomatis dibuatkan baris `pengguna`, `profil_penyewa`, dan `keranjang` (hanya Gmail).
- Semua perubahan data penting dicatat ke `log_aktivitas` (siapa, kapan, apa).
- Harga barang hanya bisa diubah admin; penyewa tidak bisa memverifikasi dirinya sendiri.
- Stok di web diperbarui real-time saat ada perubahan sewa.

### View

`v_katalog`, `v_ulasan_publik`, `v_sedang_disewa`, `v_antrean_verifikasi`,
`v_antrean_pengembalian_dana`, `v_aktivitas_staff`.

### Bucket Storage

| Bucket | Akses |
|---|---|
| `foto-barang`, `info-toko` | Publik (baca), staff/admin yang mengelola |
| `ktp` | Privat: pemilik dan staff/admin |
| `bukti-kerusakan`, `bukti-refund` | Privat: staff/admin |

---

## Alur Status Penyewaan

```
menunggu_dp --(DP dikonfirmasi)--> siap_ambil --(barang diserahkan)--> sedang_disewa --(barang kembali)--> selesai
     |                                  |
     |-- lewat batas bayar --> kedaluwarsa
     '-- dibatalkan <--------------------'  (setelah DP: pengajuan refund ke staff)
```

---

## Aturan Bisnis

- DP **20%** lewat QRIS; pelunasan **tunai** saat pengambilan. Nilai bisa diubah admin di tabel `pengaturan`.
- Booking yang tidak dibayar DP sampai batas waktu (default 60 menit) tidak dianggap dan stoknya dilepas.
- Barang boleh diambil mulai **pukul 17.00 hari sebelum** tanggal sewa. Tidak ada jasa antar.
- Penyewa harus **terverifikasi** (KTP diperiksa staff) dan tidak masuk daftar hitam untuk menyewa. KTP asli ditahan selama masa sewa.
- Batal setelah DP: sebagian DP dikembalikan ke akun pengirim (persentase di `pengaturan`), diproses staff.
- Tambah hari diajukan penyewa, disetujui staff sesuai stok, dibayar tunai saat barang kembali.
- Keterlambatan dan kerusakan dikenakan denda yang dicatat staff.
- Barang rusak: staff melapor, admin menyetujui (stok berkurang), lalu mengembalikan ke stok setelah diperbaiki.
- Harga barang wajib lebih dari 0 dan hanya admin yang boleh mengubahnya.

---

## Cara Menjalankan

### 1. Prasyarat
- Flutter SDK (versi stabil terbaru, Dart 3 atau lebih baru) dan editor (VS Code atau Android Studio).
- Akun Supabase (paket gratis cukup untuk uji coba).

### 2. Siapkan Supabase
1. Buat proyek baru di Supabase.
2. Buka **SQL Editor** dan jalankan file SQL `01` sampai `06` secara berurutan (`00` hanya jika perlu).
3. **Authentication > Sign In / Providers > Email**: matikan *Confirm email* untuk uji coba.
4. **Authentication > Emails > Reset Password**: pastikan isi email memuat `{{ .Token }}` agar kode 6 digit terkirim, contoh:
   ```html
   <h2>Reset password Bumi Rent Outdoor</h2>
   <p>Kode Anda: <b>{{ .Token }}</b></p>
   ```
5. (Opsional) Unggah gambar QRIS toko ke bucket `info-toko`, lalu jalankan:
   ```sql
   UPDATE info_toko SET gambar_qris = 'nama_file_qris.png' WHERE id = 1;
   ```
6. Ambil **Project URL** dan **anon public key** di *Project Settings > API*.

### 3. Siapkan Flutter
1. Pasang paket:
   ```
   flutter pub add supabase_flutter image_picker
   ```
2. Pastikan `pubspec.yaml` mendaftarkan gambar:
   ```yaml
   flutter:
     uses-material-design: true
     assets:
       - assets/images/
   ```
3. Isi `lib/pengaturan/konstanta.dart`:
   ```dart
   const supabaseUrl = 'https://oiyffqsqycqqozlaogbj.supabase.co';
   const supabaseAnonKey = 'sb_publishable_IzS5f4_emIlBoqtThrtVfg_JLZPoHAG';
   ```
4. Izin platform:
   - **Android**: tambahkan `<uses-permission android:name="android.permission.INTERNET"/>` di `android/app/src/main/AndroidManifest.xml`.
   - **iOS**: tambahkan `NSCameraUsageDescription` dan `NSPhotoLibraryUsageDescription` di `ios/Runner/Info.plist`.

### 4. Akun pertama
Jalankan `05_akun_contoh.sql` (setelah mengganti email Gmail dan password-nya). Untuk menjadikan akun tertentu admin atau staff:
```sql
UPDATE pengguna SET peran = 'admin' WHERE email = 'admin.bumi@gmail.com';
UPDATE pengguna SET peran = 'staff' WHERE email = 'staff.bumi@gmail.com';
```

### 5. Jalankan
```
flutter clean
flutter pub get
flutter run
```

---

## Akun siap pakai

1. fadil1@gmail.com ; password : 112233            = User
2. staff.bumi@gmail.com ; password : Staff@12345   = Staff
3. admin.bumi@gmail.com ; password : Admin@12345   = Admin

---

## Alur Uji Coba

1. Login sebagai penyewa (terverifikasi), buka **Katalog**, pilih tanggal, tambahkan barang ke keranjang.
2. Di **Keranjang**, tekan *Konfirmasi Sewa & Bayar DP*; halaman QRIS dan hitung mundur tampil. (pada projek ini menggunakan konfirmasi dari staff, belum menggunakan qris nyata karna keterbatasan biaya)
3. Login sebagai staff: **Transaksi > Menunggu DP > buka pesanan > Konfirmasi DP Diterima**.
4. Layar penyewa otomatis berubah dan menampilkan **kode booking**.
5. Staff memasukkan kode booking, lalu **Serahkan Barang** (admin dapat mencentang "abaikan jadwal" untuk uji coba).
6. Staff memilih **Terima Pengembalian Barang**, periksa barang, catat denda bila ada.
7. Penyewa memberi rating dari **Riwayat**.
8. Uji laporan kerusakan: staff melapor, admin menyetujui (stok turun), lalu mengembalikan ke stok (stok naik).

---

## Keamanan

- Aplikasi hanya memakai **anon key**. **Jangan pernah** menaruh `service_role` key di aplikasi atau repositori.
- Data dilindungi **Row Level Security**: penyewa hanya melihat datanya sendiri, staff dan admin sesuai peran.
- Foto KTP disimpan di bucket privat dan hanya bisa dibuka lewat tautan sementara.
- Password dikelola Supabase Auth (tidak disimpan di tabel aplikasi).
- Jangan mengunggah kunci Supabase asli ke repositori publik; ganti nilai di `konstanta.dart` dengan penampung sebelum commit.

---

## Batasan dan Rencana Pengembangan

- Konfirmasi DP saat ini **manual oleh staff**. Rencana: integrasi payment gateway QRIS dinamis (misalnya Midtrans) lewat Supabase Edge Functions dan webhook untuk deteksi pembayaran otomatis.
- Refund DP masih ditransfer manual oleh staff.
- Katalog tanpa login dan halaman admin berbasis web (PHP) direncanakan terpisah dari aplikasi ini.
- Pesanan mendatang yang sudah memesan barang tidak dibatalkan otomatis saat barang ditarik untuk perbaikan.
- Proyek Supabase paket gratis dijeda otomatis jika lama tidak aktif.

---

## Penulis

Dikembangkan oleh **Fadiel dan Denta**. Kontak: ( 083877446566 - fadielrachmadani46@gmail.com ).
