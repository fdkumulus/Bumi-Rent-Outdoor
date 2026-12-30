import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../komponen/animasi.dart';
import '../../komponen/logo.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_auth.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'halaman_daftar.dart';
import 'lupa_password.dart';

// Lama layar pembuka kalau halaman login muncul lagi setelah "Keluar"
const _lamaSplashSetelahLogoutMs = 400;

/// ANIMASI PEMBUKA:
///   layar pembuka (logo di tengah) -> lembaran putih melengkung naik ->
///   logo pindah ke kiri atas -> form login muncul.
///
/// ANIMASI PERALIHAN (setelah login berhasil):
///   form memudar turun -> hijau mengecil jadi header & lengkungnya meluruh
///   rata -> logo meluncur ke posisi header Beranda -> Beranda tampil.
///
/// Dipakai semua peran. Penyewa bisa mendaftar; akun staff/admin dibuat admin
/// lewat database.
class HalamanLogin extends StatefulWidget {
  final bool splashPanjang;
  final void Function(bool) aturTahan;
  const HalamanLogin({
    super.key,
    required this.splashPanjang,
    required this.aturTahan,
  });

  @override
  State<HalamanLogin> createState() => _HalamanLoginState();
}

enum _StatusTombol { diam, memuat, selesai }

class _HalamanLoginState extends State<HalamanLogin>
    with TickerProviderStateMixin {
  // ---------- Animasi pembuka ----------
  late final AnimationController _animasi = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final Animation<double> _geser = CurvedAnimation(
    parent: _animasi,
    curve: const Interval(0.0, 0.65, curve: Curves.easeInOutCubic),
  );
  late final Animation<double> _slogan = CurvedAnimation(
    parent: _animasi,
    curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
  );
  late final Animation<double> _judul = CurvedAnimation(
    parent: _animasi,
    curve: const Interval(0.5, 0.85, curve: Curves.easeOut),
  );
  late final Animation<double> _formMuncul = CurvedAnimation(
    parent: _animasi,
    curve: const Interval(0.55, 1.0, curve: Curves.easeOutCubic),
  );

  // ---------- Animasi peralihan ke dashboard ----------
  late final AnimationController _keluar = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  late final Animation<double> _formHilang = CurvedAnimation(
    parent: _keluar,
    curve: const Interval(0.0, 0.35, curve: Curves.easeIn),
  );
  late final Animation<double> _teksHilang = CurvedAnimation(
    parent: _keluar,
    curve: const Interval(0.0, 0.25, curve: Curves.easeIn),
  );
  late final Animation<double> _hijauMengecil = CurvedAnimation(
    parent: _keluar,
    curve: const Interval(0.2, 0.95, curve: Curves.easeInOutCubic),
  );
  late final Animation<double> _logoPindah = CurvedAnimation(
    parent: _keluar,
    curve: const Interval(0.1, 0.95, curve: Curves.easeInOutCubic),
  );

  final _kunciForm = GlobalKey<FormState>();
  final _emailC = TextEditingController();
  final _passwordC = TextEditingController();
  bool _sembunyikan = true;
  _StatusTombol _tombol = _StatusTombol.diam;

  @override
  void initState() {
    super.initState();
    final tunda =
        widget.splashPanjang ? lamaSplashMs : _lamaSplashSetelahLogoutMs;
    Future.delayed(Duration(milliseconds: tunda), () {
      if (mounted) _animasi.forward();
    });
  }

  @override
  void dispose() {
    _animasi.dispose();
    _keluar.dispose();
    _emailC.dispose();
    _passwordC.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_tombol != _StatusTombol.diam) return;
    if (!_kunciForm.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _tombol = _StatusTombol.memuat);
    // Minta GerbangAuth menahan halaman ini sampai animasi peralihan selesai
    widget.aturTahan(true);
    try {
      await LayananAuth.masuk(_emailC.text.trim(), _passwordC.text);
      // Pastikan akun ini staff/admin yang aktif (penyewa ditolak di sini)
      await LayananAuth.periksaAkses();
    } catch (e) {
      // Jika sempat login tetapi tidak berhak, pastikan keluar lagi
      try {
        await LayananAuth.keluar();
      } catch (_) {}
      widget.aturTahan(false);
      if (!mounted) return;
      setState(() => _tombol = _StatusTombol.diam);
      tampilPesan(context, pesanError(e), galat: true);
      return;
    }

    if (!mounted) {
      widget.aturTahan(false);
      return;
    }
    setState(() => _tombol = _StatusTombol.selesai);
    await _jalankanPeralihan();
  }

  /// Memutar animasi keluar, lalu menyerahkan layar ke dashboard.
  Future<void> _jalankanPeralihan() async {
    // Jeda singkat supaya tanda centang di tombol sempat terlihat
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) {
      widget.aturTahan(false);
      return;
    }
    FocusScope.of(context).unfocus();
    await _keluar.forward();
    widget.aturTahan(false);
  }

  Future<void> _bukaDaftar() async {
    final berhasil = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => HalamanDaftar(aturTahan: widget.aturTahan),
      ),
    );
    // Daftar berhasil & langsung masuk: putar animasi peralihan yang sama
    if (berhasil == true) {
      if (!mounted) {
        widget.aturTahan(false);
        return;
      }
      setState(() => _tombol = _StatusTombol.selesai);
      await _jalankanPeralihan();
    }
  }

  void _bukaLupaPassword() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HalamanLupaPassword(aturTahan: widget.aturTahan),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final ukuran = media.size;
    final atasAman = media.padding.top;
    final tinggiKeyboard = media.viewInsets.bottom;
    final tinggiLembaran = ukuran.height * 0.72;

    const logoBesar = 190.0;
    const logoKecil = 76.0;
    const logoDashboard = 52.0;

    // Tinggi hijau di Beranda, dan tinggi hijau yang "tersembunyi" di balik
    // lengkung lembaran putih (titik terendah lengkung = 48px + 2px cadangan)
    final tinggiHeaderAkhir = tinggiHeaderBeranda(context);
    final tinggiHijauSetelahBuka = ukuran.height - tinggiLembaran + 50;

    final form = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 64, 24, tinggiKeyboard + 24),
      child: _bangunForm(),
    );

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: warnaLatar,
      body: AnimatedBuilder(
        animation: Listenable.merge([_animasi, _keluar]),
        child: form,
        builder: (context, formStatis) {
          final buka = _geser.value;
          final k = _hijauMengecil.value; // 0 -> 1 saat peralihan
          final kLogo = _logoPindah.value;

          // Selama pembuka & splash, hijau memenuhi layar.
          final tinggiHijau = _keluar.value == 0
              ? ukuran.height
              : lerpDouble(tinggiHijauSetelahBuka, tinggiHeaderAkhir, k)!;

          // Posisi & ukuran logo: tengah -> kiri atas -> posisi header Beranda
          final u = lerpDouble(lerpDouble(logoBesar, logoKecil, buka)!,
              logoDashboard, kLogo)!;
          final kiri = lerpDouble(
              lerpDouble((ukuran.width - logoBesar) / 2, 24, buka)!, 20, kLogo)!;
          final atas = lerpDouble(
              lerpDouble(ukuran.height / 2 - logoBesar / 2 - 30, atasAman + 28,
                  buka)!,
              atasAman + 20,
              kLogo)!;

          return Stack(
            children: [
              // Latar hijau: penuh layar -> mengecil jadi header Beranda
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: tinggiHijau,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [warnaHijau, warnaHijauTua],
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(28 * k),
                    ),
                  ),
                ),
              ),

              // Slogan layar pembuka
              Positioned(
                left: 0,
                right: 0,
                top: ukuran.height / 2 + logoBesar / 2 - 10,
                child: Opacity(
                  opacity: 1 - _slogan.value,
                  child: const Text(
                    'Sewa perlengkapan outdoor',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),

              // Teks di samping logo kecil (hilang saat peralihan)
              Positioned(
                left: 24 + logoKecil + 16,
                right: 24,
                top: atasAman + 28,
                height: logoKecil,
                child: Opacity(
                  opacity: _judul.value * (1 - _teksHilang.value),
                  child: Transform.translate(
                    offset: Offset(0, (1 - _judul.value) * 12),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bumi Rent Outdoor',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Selamat datang! Masuk untuk melanjutkan.',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Lembaran putih melengkung (naik dari bawah)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: tinggiLembaran,
                child: Transform.translate(
                  offset: Offset(0, (1 - buka) * tinggiLembaran),
                  child: ClipPath(
                    clipper: _PotongLengkung(),
                    child: Container(
                      color: warnaLatar,
                      child: IgnorePointer(
                        ignoring: _tombol != _StatusTombol.diam,
                        child: Opacity(
                          opacity:
                              _formMuncul.value * (1 - _formHilang.value),
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              (1 - _formMuncul.value) * 24 +
                                  _formHilang.value * 40,
                            ),
                            child: formStatis,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Logo: tengah -> kiri atas -> tepat di header Beranda
              Positioned(
                left: kiri,
                top: atas,
                child: LogoBumi(ukuran: u),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bangunForm() {
    return Form(
      key: _kunciForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Login',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),
          const LabelIsian('Email'),
          TextFormField(
            controller: _emailC,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: dekorasiIsian('Masukkan email'),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
              if (!v.contains('@')) return 'Format email tidak valid';
              return null;
            },
          ),
          const SizedBox(height: 16),
          const LabelIsian('Password'),
          TextFormField(
            controller: _passwordC,
            obscureText: _sembunyikan,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _login(),
            decoration: dekorasiIsian(
              'Masukkan password',
              ikonKanan: IconButton(
                icon: Icon(
                  _sembunyikan
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () => setState(() => _sembunyikan = !_sembunyikan),
              ),
            ),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _bukaLupaPassword,
              child: const Text('Lupa password?',
                  style: TextStyle(color: Colors.black87, fontSize: 12)),
            ),
          ),
          const SizedBox(height: 8),
          _bangunTombol(),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Belum punya akun? ',
                  style: TextStyle(color: Colors.grey, fontSize: 13)),
              GestureDetector(
                onTap: _bukaDaftar,
                child: const Text(
                  'Daftar',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: warnaHijau,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Tombol Login: berubah jadi bulat + loading saat ditekan
  Widget _bangunTombol() {
    return LayoutBuilder(
      builder: (context, batas) {
        final sibuk = _tombol != _StatusTombol.diam;
        return Center(
          child: GestureDetector(
            onTap: _login,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
              width: sibuk ? 56 : batas.maxWidth,
              height: 52,
              decoration: BoxDecoration(
                color: _tombol == _StatusTombol.selesai
                    ? Colors.green
                    : warnaHijau,
                borderRadius: BorderRadius.circular(28),
              ),
              alignment: Alignment.center,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: switch (_tombol) {
                  _StatusTombol.diam => const Text(
                      'Login',
                      key: ValueKey('diam'),
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  _StatusTombol.memuat => const SizedBox(
                      key: ValueKey('memuat'),
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    ),
                  _StatusTombol.selesai => const Icon(
                      Icons.check,
                      key: ValueKey('selesai'),
                      color: Colors.white,
                    ),
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Tepi atas lembaran putih dibuat melengkung ke bawah di tengah.
class _PotongLengkung extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const dalam = 48.0;
    return Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(size.width / 2, dalam * 2, size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
