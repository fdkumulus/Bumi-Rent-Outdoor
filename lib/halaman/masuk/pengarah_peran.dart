import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_auth.dart';
import '../../model/model.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import '../penyewa/kerangka_penyewa.dart';
import '../staf/kerangka_staf.dart';

/// Setelah login, mengarahkan ke dashboard yang sesuai peran:
///   user         -> dashboard penyewa
///   staff/admin  -> dashboard staff
/// Saat aplikasi dibuka kembali, data akun dimuat dulu.
class PengarahPeran extends StatefulWidget {
  const PengarahPeran({super.key});

  @override
  State<PengarahPeran> createState() => _PengarahPeranState();
}

class _PengarahPeranState extends State<PengarahPeran> {
  String? _galat;

  @override
  void initState() {
    super.initState();
    if (SesiStaf.akun == null) _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      await LayananAuth.periksaAkses();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => _galat = pesanError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final akun = SesiStaf.akun;
    if (akun == null) {
      return Scaffold(
        body: _galat != null
            ? TampilanGagal(pesan: _galat!, saatCobaLagi: _muat)
            : const Center(child: CircularProgressIndicator(color: warnaHijau)),
      );
    }
    return akun.peran == 'user' ? const KerangkaPenyewa() : const KerangkaStaf();
  }
}
