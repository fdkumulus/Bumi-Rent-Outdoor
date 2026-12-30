import 'package:flutter/material.dart';

import '../../komponen/animasi.dart';
import '../../komponen/logo.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../model/model.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'detail_sewa_penyewa.dart';
import 'info_toko.dart';
import 'notifikasi_penyewa.dart';

/// Beranda penyewa: sapaan, status verifikasi, pesanan aktif, notifikasi.
/// Header hijau SELALU tampil lebih dulu (sama persis dengan hasil akhir
/// animasi login), lalu isi di bawahnya muncul satu per satu.
class BerandaPenyewa extends StatefulWidget {
  final void Function(int) pindahTab;
  const BerandaPenyewa({super.key, required this.pindahTab});

  @override
  State<BerandaPenyewa> createState() => _BerandaPenyewaState();
}

class _BerandaPenyewaState extends State<BerandaPenyewa> {
  Baris? _profil;
  List<Baris> _riwayat = [];
  List<Baris> _notif = [];
  Baris? _toko;
  bool _siap = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final profil = await LayananPenyewa.profil();
      final riwayat = await LayananPenyewa.riwayat();
      final notif = await LayananPenyewa.notifikasi();
      final toko = await LayananPenyewa.infoToko();
      await LayananPenyewa.segarkanNotifikasi();
      if (!mounted) return;
      setState(() {
        _profil = profil;
        _riwayat = riwayat;
        _notif = notif.where((n) => n['dibaca'] != true).toList();
        _toko = toko;
        _siap = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _galat = pesanError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: warnaHijau,
      onRefresh: _muat,
      child: ListView(
        padding: EdgeInsets.zero,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _bangunHeader(context),
          if (_siap)
            _bangunIsi()
          else if (_galat != null)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: TampilanGagal(pesan: _galat!, saatCobaLagi: _muat),
            )
          else
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                      strokeWidth: 3, color: warnaHijau),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Ukuran header HARUS sama dengan hasil akhir animasi login
  // (lihat tinggiHeaderBeranda): atas 20 + logo 52 + 20 + tombol 52 + bawah 28.
  Widget _bangunHeader(BuildContext context) {
    final akun = SesiStaf.akun!;
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 20, 20, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [warnaHijau, warnaHijauTua],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const LogoBumi(ukuran: 52),
              const SizedBox(width: 14),
              Expanded(
                child: MunculBertahap(
                  urutan: 0,
                  anak: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${akun.namaDepan}!',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        akun.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          MunculBertahap(
            urutan: 1,
            anak: FilledButton.icon(
              onPressed: () => widget.pindahTab(1),
              icon: const Icon(Icons.search),
              label: const Text('Lihat katalog alat'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: warnaHijau,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerVerifikasi() {
    final p = _profil!;
    final status = p['status_verifikasi'] as String;

    if (p['diblacklist'] == true) {
      return _Banner(
        warna: Colors.red.shade50,
        ikon: Icons.block,
        warnaIkon: Colors.red.shade700,
        teks: 'Akun Anda tidak dapat melakukan penyewaan. Hubungi toko untuk informasi.',
      );
    }
    switch (status) {
      case 'belum_lengkap':
        return _Banner(
          warna: const Color(0xFFFFF4E0),
          ikon: Icons.warning_amber_rounded,
          warnaIkon: const Color(0xFFB26A00),
          teks: 'Lengkapi biodata dan unggah foto KTP agar bisa menyewa.',
          saatDiketuk: () => widget.pindahTab(4),
        );
      case 'menunggu':
        return const _Banner(
          warna: Color(0xFFE8F0FE),
          ikon: Icons.hourglass_top,
          warnaIkon: Color(0xFF1A56C4),
          teks: 'KTP Anda sedang diperiksa staff. Anda akan mendapat notifikasi setelah selesai.',
        );
      case 'ditolak':
        return _Banner(
          warna: Colors.red.shade50,
          ikon: Icons.error_outline,
          warnaIkon: Colors.red.shade700,
          teks: 'Verifikasi ditolak: ${p['catatan_verifikasi'] ?? '-'}. Ketuk untuk unggah ulang KTP.',
          saatDiketuk: () => widget.pindahTab(4),
        );
      default:
        return const _Banner(
          warna: warnaHijauMuda,
          ikon: Icons.verified_outlined,
          warnaIkon: warnaHijau,
          teks: 'Akun terverifikasi. Anda siap menyewa!',
        );
    }
  }

  Widget _bangunIsi() {
    final aktif = _riwayat
        .where((r) => ['menunggu_dp', 'siap_ambil', 'sedang_disewa']
            .contains(r['status']))
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: MunculBertahap(
        urutan: 2,
        anak: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _bannerVerifikasi(),

            // ---------- Notifikasi ----------
            if (_notif.isNotEmpty) ...[
              JudulBagian(
                'Notifikasi baru',
                kanan: TextButton(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (c) => const NotifikasiPenyewa()),
                    );
                    await _muat();
                  },
                  child: const Text('Lihat semua'),
                ),
              ),
              for (final n in _notif.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Kotak(
                    warna: warnaHijauMuda,
                    jarakDalam: const EdgeInsets.all(12),
                    isi: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n['judul'] as String,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13)),
                        const SizedBox(height: 2),
                        Text(n['isi'] as String,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
            ],

            // ---------- Pesanan aktif ----------
            const JudulBagian('Pesanan aktif'),
            if (aktif.isEmpty)
              const Kotak(
                isi: Text(
                  'Belum ada pesanan aktif. Pilih alat di katalog untuk mulai menyewa.',
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
              )
            else
              for (final r in aktif)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Kotak(
                    saatDiketuk: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (c) =>
                                DetailSewaPenyewa(sewaId: r['id'] as int)),
                      );
                      await _muat();
                    },
                    isi: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (r['kode_booking'] != null)
                                Text('${r['kode_booking']}',
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 5,
                                      color: warnaHijauTua,
                                    ))
                              else
                                const Text('Menunggu pembayaran DP',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14)),
                              const SizedBox(height: 2),
                              Text(
                                '${tanggalIndo(bacaTanggal(r['tanggal_mulai']))} - ${tanggalIndo(bacaTanggal(r['tanggal_selesai']))}',
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        ChipStatus(r['status'] as String),
                      ],
                    ),
                  ),
                ),

            // ---------- Info toko ----------
            const JudulBagian('Tempat sewa'),
            Kotak(
              saatDiketuk: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (c) => const HalamanInfoToko()),
              ),
              isi: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: warnaHijauMuda,
                    child: Icon(Icons.store_mall_directory_outlined,
                        color: warnaHijau),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((_toko?['nama_toko'] as String?) ?? 'Bumi Rent Outdoor',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          (_toko?['alamat'] as String?) ?? 'Alamat belum diisi',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 2),
                        const Text('Lihat alamat, jam buka, dan aturan sewa',
                            style: TextStyle(fontSize: 12, color: warnaHijau)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final Color warna;
  final IconData ikon;
  final Color warnaIkon;
  final String teks;
  final VoidCallback? saatDiketuk;
  const _Banner({
    required this.warna,
    required this.ikon,
    required this.warnaIkon,
    required this.teks,
    this.saatDiketuk,
  });

  @override
  Widget build(BuildContext context) {
    return Kotak(
      warna: warna,
      saatDiketuk: saatDiketuk,
      isi: Row(
        children: [
          Icon(ikon, color: warnaIkon),
          const SizedBox(width: 12),
          Expanded(child: Text(teks, style: const TextStyle(fontSize: 13))),
          if (saatDiketuk != null) const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
