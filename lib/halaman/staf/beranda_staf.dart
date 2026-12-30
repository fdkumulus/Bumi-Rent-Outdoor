import 'package:flutter/material.dart';

import '../../komponen/animasi.dart';
import '../../komponen/logo.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../model/model.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'dialog_kode_booking.dart';

/// Beranda staff/admin: ringkasan pekerjaan yang menunggu.
/// Header hijau SELALU tampil lebih dulu (sama persis dengan hasil akhir
/// animasi login), lalu isi di bawahnya muncul satu per satu.
class BerandaStaf extends StatefulWidget {
  final void Function(int) pindahTab;
  const BerandaStaf({super.key, required this.pindahTab});

  @override
  State<BerandaStaf> createState() => _BerandaStafState();
}

class _BerandaStafState extends State<BerandaStaf> {
  Map<String, int>? _angka;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final a = await LayananData.ringkasanBeranda();
      if (!mounted) return;
      setState(() => _angka = a);
    } catch (e) {
      if (!mounted) return;
      setState(() => _galat = pesanError(e));
    }
  }

  void _bukaTransaksi(String filter) {
    SesiStaf.filterTransaksi.value = filter;
    widget.pindahTab(1);
  }

  void _bukaAntrean(String segmen) {
    SesiStaf.segmenAntrean.value = segmen;
    widget.pindahTab(2);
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
          if (_angka != null)
            _bangunIsi(_angka!)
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
              // Logo sudah ada di posisi ini sejak animasi login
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
                        '${akun.labelPeran} • ${akun.email}',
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
              onPressed: () => bukaDialogKodeBooking(context),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Masukkan kode booking'),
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

  Widget _bangunIsi(Map<String, int> a) {
    final kartu = <_Kartu>[
      _Kartu('Siap ambil', 'siap_ambil', Icons.event_available, Colors.blue.shade700,
          () => _bukaTransaksi('siap_ambil')),
      _Kartu('Sedang disewa', 'sedang_disewa', Icons.backpack_outlined, warnaHijau,
          () => _bukaTransaksi('sedang_disewa')),
      _Kartu('Terlambat kembali', 'terlambat', Icons.alarm, Colors.red.shade700,
          () => _bukaTransaksi('sedang_disewa')),
      _Kartu('Menunggu DP', 'menunggu_dp', Icons.hourglass_top, Colors.orange.shade800,
          () => _bukaTransaksi('menunggu_dp')),
      _Kartu('Verifikasi KTP', 'ktp', Icons.badge_outlined, Colors.purple.shade600,
          () => _bukaAntrean('ktp')),
      _Kartu('Refund', 'refund', Icons.payments_outlined, Colors.teal.shade700,
          () => _bukaAntrean('refund')),
      _Kartu('Perpanjangan', 'perpanjangan', Icons.more_time, Colors.indigo.shade600,
          () => _bukaAntrean('perpanjangan')),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: MunculBertahap(
        urutan: 2,
        anak: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const JudulBagian('Perlu ditangani'),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.9,
              children: [
                for (final k in kartu) _KartuAngka(kartu: k, nilai: a[k.kunci] ?? 0),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Tarik layar ke bawah untuk menyegarkan data.',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

class _Kartu {
  final String label;
  final String kunci;
  final IconData ikon;
  final Color warna;
  final VoidCallback aksi;
  _Kartu(this.label, this.kunci, this.ikon, this.warna, this.aksi);
}

class _KartuAngka extends StatelessWidget {
  final _Kartu kartu;
  final int nilai;
  const _KartuAngka({required this.kartu, required this.nilai});

  @override
  Widget build(BuildContext context) {
    return Kotak(
      saatDiketuk: kartu.aksi,
      jarakDalam: const EdgeInsets.all(12),
      isi: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: kartu.warna.withAlpha(30),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(kartu.ikon, color: kartu.warna, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AngkaBerhitung(
                  nilai: nilai,
                  gaya: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800),
                ),
                Text(kartu.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
