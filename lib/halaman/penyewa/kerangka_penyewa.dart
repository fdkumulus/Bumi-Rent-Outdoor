import 'dart:async';

import 'package:flutter/material.dart';

import '../../layanan/layanan_penyewa.dart';
import '../../model/sesi_penyewa.dart';
import '../../pengaturan/konstanta.dart';
import 'beranda_penyewa.dart';
import 'katalog_penyewa.dart';
import 'keranjang_penyewa.dart';
import 'profil_penyewa.dart';
import 'riwayat_penyewa.dart';

/// Kerangka dashboard penyewa: isi halaman + navigasi di bawah.
///  - Navigasi bawah meluncur naik saat dashboard pertama muncul.
///  - Pindah tab memakai efek memudar + naik tipis.
///  - Tiap kali pindah tab, data halaman dimuat ulang (selalu terbaru).
class KerangkaPenyewa extends StatefulWidget {
  const KerangkaPenyewa({super.key});

  @override
  State<KerangkaPenyewa> createState() => _KerangkaPenyewaState();
}

class _KerangkaPenyewaState extends State<KerangkaPenyewa>
    with TickerProviderStateMixin {
  int _tabAktif = 0;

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
    // Angka lencana (keranjang & notifikasi); gagal pun tidak masalah
    LayananPenyewa.segarkanBadgeKeranjang().catchError((Object e) {});
    LayananPenyewa.segarkanNotifikasi().catchError((Object e) => 0);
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
        return BerandaPenyewa(pindahTab: _pindahTab);
      case 1:
        return const KatalogPenyewa();
      case 2:
        return KeranjangPenyewa(pindahTab: _pindahTab);
      case 3:
        return const RiwayatPenyewa();
      default:
        return const ProfilPenyewa();
    }
  }

  @override
  Widget build(BuildContext context) {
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
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: warnaHijau),
              label: 'Beranda',
            ),
            const NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront, color: warnaHijau),
              label: 'Katalog',
            ),
            NavigationDestination(
              icon: ValueListenableBuilder<int>(
                valueListenable: SesiPenyewa.jumlahKeranjang,
                builder: (context, n, anak) => Badge(
                  isLabelVisible: n > 0,
                  label: Text('$n'),
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
              ),
              selectedIcon: ValueListenableBuilder<int>(
                valueListenable: SesiPenyewa.jumlahKeranjang,
                builder: (context, n, anak) => Badge(
                  isLabelVisible: n > 0,
                  label: Text('$n'),
                  child: const Icon(Icons.shopping_cart, color: warnaHijau),
                ),
              ),
              label: 'Keranjang',
            ),
            const NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long, color: warnaHijau),
              label: 'Riwayat',
            ),
            NavigationDestination(
              icon: ValueListenableBuilder<int>(
                valueListenable: SesiPenyewa.belumDibaca,
                builder: (context, n, anak) => Badge(
                  isLabelVisible: n > 0,
                  label: Text('$n'),
                  child: const Icon(Icons.person_outline),
                ),
              ),
              selectedIcon: ValueListenableBuilder<int>(
                valueListenable: SesiPenyewa.belumDibaca,
                builder: (context, n, anak) => Badge(
                  isLabelVisible: n > 0,
                  label: Text('$n'),
                  child: const Icon(Icons.person, color: warnaHijau),
                ),
              ),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
