import 'package:supabase_flutter/supabase_flutter.dart';

import '../model/model.dart';
import 'klien_supabase.dart';

/// Login, daftar (khusus penyewa), reset password, dan keluar.
/// Akun staff/admin dibuat admin lewat database.
class LayananAuth {
  static Future<AuthResponse> masuk(String email, String password) {
    return supabase.auth.signInWithPassword(email: email, password: password);
  }

  /// Pendaftaran penyewa. Data biodata dikirim sebagai metadata, lalu trigger
  /// di database otomatis membuat baris pengguna + profil + keranjang.
  static Future<AuthResponse> daftar({
    required String nama,
    required String email,
    required String password,
    required String noHp,
    required String alamat,
    required int usia,
  }) {
    return supabase.auth.signUp(
      email: email,
      password: password,
      data: {
        'nama_lengkap': nama,
        'no_hp': noHp,
        'alamat': alamat,
        'usia': usia,
      },
    );
  }

  /// Langkah 1 reset password: kirim kode 6 digit ke Gmail.
  static Future<void> kirimKodeReset(String email) {
    return supabase.auth.resetPasswordForEmail(email);
  }

  /// Langkah 2 reset password: cek kode, pasang password baru, lalu keluar
  /// supaya penyewa login ulang dengan password barunya.
  static Future<void> ubahPasswordDenganKode({
    required String email,
    required String kode,
    required String passwordBaru,
  }) async {
    await supabase.auth.verifyOTP(
      email: email,
      token: kode,
      type: OtpType.recovery,
    );
    await supabase.auth.updateUser(UserAttributes(password: passwordBaru));
    await keluar();
  }

  /// Data akun yang sedang login (peran, aktif/tidak)
  static Future<Akun> ambilAkunSaya() async {
    final idAuth = supabase.auth.currentUser!.id;
    final baris = await supabase
        .from('pengguna')
        .select('id, nama_lengkap, email, peran, aktif')
        .eq('auth_id', idAuth)
        .single();
    return Akun.dariMap(baris);
  }

  /// Memuat akun yang login dan memastikan akunnya masih aktif.
  /// Jika dinonaktifkan, otomatis keluar dan melempar pesan yang jelas.
  static Future<Akun> periksaAkses() async {
    final akun = await ambilAkunSaya();
    if (!akun.aktif) {
      await keluar();
      throw const FormatException(
          'Akun ini sudah dinonaktifkan. Hubungi admin.');
    }
    SesiStaf.akun = akun;
    return akun;
  }

  static Future<void> keluar() async {
    SesiStaf.akun = null;
    await supabase.auth.signOut();
  }
}
