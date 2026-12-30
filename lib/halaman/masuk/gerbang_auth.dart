import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../layanan/klien_supabase.dart';
import 'halaman_login.dart';
import 'pengarah_peran.dart';

/// "Penjaga pintu" aplikasi:
///  - belum login  -> halaman login
///  - sudah login  -> dashboard sesuai peran (penyewa / staff / admin)
///
/// Saat login BARU berhasil, halaman login "ditahan" dulu (_menahan) supaya
/// animasi peralihan bisa selesai. Setelah selesai, halaman login memanggil
/// aturTahan(false) dan dashboard muncul tanpa terlihat ada sambungan.
class GerbangAuth extends StatefulWidget {
  const GerbangAuth({super.key});

  @override
  State<GerbangAuth> createState() => _GerbangAuthState();
}

class _GerbangAuthState extends State<GerbangAuth> {
  bool _menahan = false;
  bool _splashSudahDiputar = false;

  void _aturTahan(bool nilai) {
    if (mounted) setState(() => _menahan = nilai);
  }

  static const _kunciLogin = ValueKey('halaman-login');
  static const _kunciDashboard = ValueKey('dashboard');

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final sesi = snapshot.data?.session ?? supabase.auth.currentSession;
        final tampilLogin = sesi == null || _menahan;

        final Widget halaman;
        if (tampilLogin) {
          // Splash panjang hanya saat aplikasi pertama dibuka
          final panjang = !_splashSudahDiputar;
          _splashSudahDiputar = true;
          halaman = HalamanLogin(
            key: _kunciLogin,
            splashPanjang: panjang,
            aturTahan: _aturTahan,
          );
        } else {
          _splashSudahDiputar = true;
          halaman = const PengarahPeran(key: _kunciDashboard);
        }

        // Halaman baru memudar masuk DI ATAS halaman lama (tanpa "kedip gelap").
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          transitionBuilder: (child, animasi) => child.key == halaman.key
              ? FadeTransition(opacity: animasi, child: child)
              : child,
          child: halaman,
        );
      },
    );
  }
}
