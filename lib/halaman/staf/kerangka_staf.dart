import 'dart:async';

import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_auth.dart';
import '../../model/model.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'antrean.dart';
import 'beranda_staf.dart';
import 'lainnya.dart';
import 'stok.dart';
import 'transaksi.dart';

/// Kerangka dashboard staff/admin: isi halaman + navigasi di bawah.
///  - Navigasi bawah meluncur naik saat dashboard pertama muncul.
///  - Pindah tab memakai efek memudar + naik tipis.
///  - Tiap kali pindah tab, data halaman dimuat ulang (selalu terbaru).
class KerangkaStaf extends StatefulWidget {
  const KerangkaStaf({super.key});

  @override
  State<KerangkaStaf> createState() => _KerangkaStafState();
}

class _KerangkaStafState extends State<KerangkaStaf>
    with TickerProviderStateMixin {
  int _tabAktif = 0;
  String? _galatAkun;

  late final AnimationController _ganti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: 1,
  );
  late final Animation<double> _kurvaGanti =
      CurvedAnimation(parent: _ganti, curve: Curves.easeOutCubic);
  late final Animation<Offset> _geserGanti = Tween<Offset>(
    begin: const Offset(0, 0.02),
    end: Offset.zero,
  ).animate(_kurvaGanti);

  late final AnimationController _navMasuk = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final Animation<Offset> _geserNav = Tween<Offset>(
    begin: const Offset(0, 1),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _navMasuk, curve: Curves.easeOutCubic));
  Timer? _timerNav;

  @override
  void initState() {
    super.initState();
    _timerNav = Timer(const Duration(milliseconds: 450), () {
      if (mounted) _navMasuk.forward();
    });
    // Saat aplikasi dibuka kembali (sudah login sebelumnya), data akun belum ada
    if (SesiStaf.akun == null) _muatAkun();
  }

  Future<void> _muatAkun() async {
    setState(() => _galatAkun = null);
    try {
      await LayananAuth.periksaAkses();
      if (mounted) setState(() {});
    } catch (e) {
      // Akun tidak berhak -> periksaAkses sudah keluar; gerbang kembali ke login
      if (mounted) setState(() => _galatAkun = pesanError(e));
    }
  }

  @override
  void dispose() {
    _timerNav?.cancel();
    _ganti.dispose();
    _navMasuk.dispose();
    super.dispose();
  }

  void _pindahTab(int nomor) {
    if (nomor == _tabAktif) return;
    setState(() => _tabAktif = nomor);
    _ganti.forward(from: 0);
  }

  Widget _halaman(int nomor) {
    switch (nomor) {
      case 0:
        return BerandaStaf(pindahTab: _pindahTab);
      case 1:
        return const HalamanTransaksi();
      case 2:
        return const HalamanAntrean();
      case 3:
        return const HalamanStok();
      default:
        return const HalamanLainnya();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (SesiStaf.akun == null) {
      return Scaffold(
        body: _galatAkun != null
            ? TampilanGagal(pesan: _galatAkun!, saatCobaLagi: _muatAkun)
            : const Center(child: CircularProgressIndicator(color: warnaHijau)),
      );
    }

    return Scaffold(
      body: FadeTransition(
        opacity: _kurvaGanti,
        child: SlideTransition(
          position: _geserGanti,
          // Key membuat halaman dibuat baru (dan memuat data terbaru) tiap ganti tab
          child: KeyedSubtree(
            key: ValueKey(_tabAktif),
            child: _halaman(_tabAktif),
          ),
        ),
      ),
      bottomNavigationBar: SlideTransition(
        position: _geserNav,
        child: NavigationBar(
          selectedIndex: _tabAktif,
          onDestinationSelected: _pindahTab,
          backgroundColor: Colors.white,
          indicatorColor: warnaHijauMuda,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: warnaHijau),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long, color: warnaHijau),
              label: 'Transaksi',
            ),
            NavigationDestination(
              icon: Icon(Icons.fact_check_outlined),
              selectedIcon: Icon(Icons.fact_check, color: warnaHijau),
              label: 'Antrean',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2, color: warnaHijau),
              label: 'Stok',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu),
              selectedIcon: Icon(Icons.menu_open, color: warnaHijau),
              label: 'Lainnya',
            ),
          ],
        ),
      ),
    );
  }
}
