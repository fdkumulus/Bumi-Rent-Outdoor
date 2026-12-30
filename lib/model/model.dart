import 'package:flutter/foundation.dart';

/// Akun yang sedang login (baris di tabel `pengguna`)
class Akun {
  final int id;
  final String nama;
  final String email;
  final String peran; // admin | staff | user
  final bool aktif;

  Akun({
    required this.id,
    required this.nama,
    required this.email,
    required this.peran,
    required this.aktif,
  });

  factory Akun.dariMap(Map<String, dynamic> m) => Akun(
        id: m['id'] as int,
        nama: m['nama_lengkap'] as String,
        email: m['email'] as String,
        peran: m['peran'] as String,
        aktif: m['aktif'] as bool,
      );

  bool get admin => peran == 'admin';
  String get namaDepan => nama.trim().split(' ').first;
  String get labelPeran =>
      admin ? 'Admin' : (peran == 'staff' ? 'Staff' : 'Penyewa');
}

/// Data bersama selama aplikasi berjalan
class SesiStaf {
  /// Akun yang login (diisi setelah login berhasil)
  static Akun? akun;

  /// Filter status yang sedang dipilih di tab Transaksi
  static final ValueNotifier<String> filterTransaksi =
      ValueNotifier<String>('siap_ambil');

  /// Segmen yang sedang dipilih di tab Antrean: ktp | refund | perpanjangan
  static final ValueNotifier<String> segmenAntrean =
      ValueNotifier<String>('ktp');
}
