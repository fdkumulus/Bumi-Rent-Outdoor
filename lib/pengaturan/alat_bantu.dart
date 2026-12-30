import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 50000 -> Rp50.000
String rupiah(num nilai) {
  final s = nilai.round().toString();
  final t = s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return 'Rp$t';
}

const _namaBulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
];

/// 12 Okt 2026
String tanggalIndo(DateTime d) =>
    '${d.day} ${_namaBulan[d.month - 1]} ${d.year}';

/// 12 Okt 2026, 14.05
String waktuIndo(DateTime d) {
  final j = d.hour.toString().padLeft(2, '0');
  final m = d.minute.toString().padLeft(2, '0');
  return '${tanggalIndo(d)}, $j.$m';
}

/// Membaca kolom tanggal+jam dari database menjadi waktu lokal (WIB di HP Anda)
DateTime? bacaWaktu(dynamic v) =>
    v == null ? null : DateTime.parse(v as String).toLocal();

/// Membaca kolom tanggal saja (tanpa jam)
DateTime bacaTanggal(dynamic v) => DateTime.parse(v as String);

/// Angka dari database (bisa int atau desimal, bisa kosong) -> double
double angka(dynamic v) => v == null ? 0 : (v as num).toDouble();

int bulat(dynamic v) => v == null ? 0 : (v as num).toInt();

/// Mengubah error teknis menjadi kalimat yang mudah dipahami.
String pesanError(Object e) {
  if (e is FormatException) return e.message;
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'Email atau password salah';
    if (m.contains('not confirmed')) {
      return 'Email belum dikonfirmasi. Hubungi admin.';
    }
    if (m.contains('rate limit')) {
      return 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
    }
    return e.message;
  }
  if (e is PostgrestException) {
    if (e.code == 'PGRST116') {
      return 'Data tidak ditemukan atau akun Anda tidak punya izin melihatnya.';
    }
    if (e.code == '23503') {
      return 'Data ini sudah dipakai di data lain sehingga tidak bisa dihapus. '
          'Nonaktifkan saja.';
    }
    if (e.code == '23514' && e.message.contains('stok_masuk_akal')) {
      return 'Stok total tidak boleh lebih kecil dari jumlah yang sedang '
          'dibersihkan ditambah yang rusak.';
    }
    if (e.message.toLowerCase().contains('row-level security')) {
      return 'Akses ditolak oleh aturan keamanan. Akun Anda tidak berhak melakukan ini.';
    }
    return e.message;
  }
  if (e is StorageException) return 'Gagal mengunggah foto: ${e.message}';
  return 'Terjadi kesalahan. Periksa koneksi internet Anda.';
}

void tampilPesan(BuildContext context, String pesan, {bool galat = false}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(pesan),
    backgroundColor: galat ? Colors.red.shade700 : null,
    behavior: SnackBarBehavior.floating,
  ));
}
