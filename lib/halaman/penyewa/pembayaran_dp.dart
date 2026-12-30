import 'dart:async';

import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'aksi_sewa.dart';

/// Halaman pembayaran DP lewat QRIS. Status dicek otomatis tiap beberapa detik;
/// begitu staff mengonfirmasi DP, tampil kode booking.
class PembayaranDp extends StatefulWidget {
  final int sewaId;
  const PembayaranDp({super.key, required this.sewaId});

  @override
  State<PembayaranDp> createState() => _PembayaranDpState();
}

class _PembayaranDpState extends State<PembayaranDp> {
  Baris? _sewa;
  Baris? _toko;
  String? _galat;
  Timer? _jam;
  Timer? _cek;
  Duration _sisa = Duration.zero;

  @override
  void initState() {
    super.initState();
    _muat();
    _jam = Timer.periodic(const Duration(seconds: 1), (t) => _hitung());
    _cek = Timer.periodic(const Duration(seconds: 8), (t) => _muat(diam: true));
  }

  @override
  void dispose() {
    _jam?.cancel();
    _cek?.cancel();
    super.dispose();
  }

  void _hitung() {
    final s = _sewa;
    if (s == null || !mounted) return;
    final batas = bacaWaktu(s['batas_bayar_dp'])!;
    final sisa = batas.difference(DateTime.now());
    setState(() => _sisa = sisa.isNegative ? Duration.zero : sisa);
  }

  Future<void> _muat({bool diam = false}) async {
    if (!diam) setState(() => _galat = null);
    try {
      final sewa = await LayananPenyewa.detailSewa(widget.sewaId);
      final toko = _toko ?? await LayananPenyewa.infoToko();
      if (!mounted) return;
      setState(() {
        _sewa = sewa;
        _toko = toko;
      });
      _hitung();
    } catch (e) {
      if (!mounted || diam) return;
      setState(() => _galat = pesanError(e));
    }
  }

  Future<void> _batalkan() async {
    final ok = await batalkanSewaDialog(context,
        sewaId: widget.sewaId, status: 'menunggu_dp');
    if (ok && mounted) Navigator.pop(context);
  }

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final j = d.inHours;
    return j > 0 ? '$j:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final sewa = _sewa;
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran DP')),
      body: sewa == null
          ? (_galat != null
              ? TampilanGagal(pesan: _galat!, saatCobaLagi: _muat)
              : const Center(child: CircularProgressIndicator(color: warnaHijau)))
          : _isi(sewa),
    );
  }

  Widget _isi(Baris sewa) {
    final status = sewa['status'] as String;
    final dp = angka(sewa['jumlah_dp']);

    // ----- DP sudah diterima -----
    if (status == 'siap_ambil' || status == 'sedang_disewa' || status == 'selesai') {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 16),
          const Icon(Icons.check_circle, size: 80, color: warnaHijau),
          const SizedBox(height: 12),
          const Text('DP diterima!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Pesanan Anda siap diambil. Tunjukkan kode ini ke staff:',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          Kotak(
            warna: warnaHijauMuda,
            isi: Column(
              children: [
                Text('${sewa['kode_booking'] ?? '------'}',
                    style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 10,
                        color: warnaHijauTua)),
                const SizedBox(height: 8),
                Text(
                  'Bisa diambil mulai ${waktuIndo(bacaWaktu(sewa['waktu_ambil_mulai'])!)}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Bawa KTP asli (ditahan sebagai jaminan) dan siapkan pelunasan tunai saat mengambil barang.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Lihat Riwayat'),
          ),
        ],
      );
    }

    // ----- Dibatalkan / kedaluwarsa -----
    if (status == 'dibatalkan' || status == 'kedaluwarsa' || (_sisa == Duration.zero)) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          Icon(Icons.timer_off_outlined, size: 72, color: Colors.grey.shade500),
          const SizedBox(height: 12),
          Text(
            status == 'dibatalkan'
                ? 'Pesanan dibatalkan'
                : 'Waktu pembayaran habis',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Pesanan yang tidak dibayar DP-nya sampai batas waktu tidak dianggap. '
            'Silakan buat pesanan baru. Jika Anda sudah terlanjur membayar, hubungi toko.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali'),
          ),
        ],
      );
    }

    // ----- Menunggu pembayaran -----
    final qris = _toko?['gambar_qris'] as String?;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Kotak(
          warna: const Color(0xFFFFF4E0),
          isi: Row(
            children: [
              const Icon(Icons.timer_outlined, color: Color(0xFFB26A00)),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('Selesaikan pembayaran dalam',
                    style: TextStyle(fontSize: 13)),
              ),
              Text(_format(_sisa),
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFB26A00))),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Kotak(
          isi: Column(
            children: [
              const Text('Bayar DP sebesar',
                  style: TextStyle(fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 4),
              Text(rupiah(dp),
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: warnaHijauTua)),
              const SizedBox(height: 4),
              Text(
                  'DP ${sewa['dp_persen']}% dari total ${rupiah(angka(sewa['total_biaya']))}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 16),
              if (qris != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    LayananPenyewa.alamatInfoToko(qris),
                    height: 260,
                    fit: BoxFit.contain,
                    errorBuilder: (c, e, s) => const SizedBox(
                      height: 120,
                      child: Center(child: Text('Gambar QRIS tidak bisa dimuat')),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'QRIS toko belum diatur. Hubungi toko lewat WhatsApp '
                    '${_toko?['no_whatsapp'] ?? ''} untuk membayar DP.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Kotak(
          isi: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cara membayar',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              SizedBox(height: 6),
              Text('1. Buka aplikasi bank / e-wallet, pilih scan QRIS.',
                  style: TextStyle(fontSize: 13)),
              Text('2. Scan kode di atas dan bayar sesuai nominal DP.',
                  style: TextStyle(fontSize: 13)),
              Text('3. Tunggu staff mengonfirmasi. Halaman ini otomatis berubah saat DP diterima.',
                  style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _muat,
          child: const Text('Saya sudah bayar, cek status'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _batalkan,
          child: const Text('Batalkan pesanan'),
        ),
      ],
    );
  }
}
