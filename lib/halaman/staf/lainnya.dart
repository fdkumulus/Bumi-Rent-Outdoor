import 'package:flutter/material.dart';

import '../../komponen/dialog.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_auth.dart';
import '../../model/model.dart';
import '../../pengaturan/konstanta.dart';
import '../admin/aktivitas_staf.dart';
import '../admin/kelola_staf.dart';
import '../admin/laporan_pendapatan.dart';
import 'laporan_kerusakan.dart';
import 'sedang_disewa.dart';

/// Menu tambahan. Menu admin hanya tampil untuk akun admin.
class HalamanLainnya extends StatelessWidget {
  const HalamanLainnya({super.key});

  Future<void> _keluar(BuildContext context) async {
    final ya = await konfirmasi(context,
        judul: 'Keluar dari akun?', isi: 'Anda perlu login lagi untuk masuk.', ya: 'Keluar');
    if (!ya) return;
    // GerbangAuth otomatis kembali ke halaman login.
    await LayananAuth.keluar();
  }

  void _buka(BuildContext context, Widget halaman) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => halaman));
  }

  @override
  Widget build(BuildContext context) {
    final akun = SesiStaf.akun!;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text('Lainnya',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Kotak(
            isi: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: warnaHijauMuda,
                  child: Text(
                    akun.nama.isNotEmpty ? akun.nama[0].toUpperCase() : '?',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: warnaHijau),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(akun.nama,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(akun.email,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                Lencana(akun.labelPeran, warnaHijau),
              ],
            ),
          ),
          const JudulBagian('Operasional'),
          _Menu(
            ikon: Icons.backpack_outlined,
            judul: 'Sedang disewa',
            keterangan: 'Siapa menyewa apa saat ini',
            saatDiketuk: () => _buka(context, const HalamanSedangDisewa()),
          ),
          const SizedBox(height: 10),
          _Menu(
            ikon: Icons.build_circle_outlined,
            judul: 'Laporan kerusakan',
            keterangan: akun.admin
                ? 'Lihat dan tanggapi laporan staff'
                : 'Laporkan barang rusak dengan foto bukti',
            saatDiketuk: () => _buka(context, const HalamanLaporanKerusakan()),
          ),
          if (akun.admin) ...[
            const JudulBagian('Khusus admin'),
            _Menu(
              ikon: Icons.bar_chart,
              judul: 'Laporan pendapatan',
              keterangan: 'Per hari, minggu, bulan, dan tahun',
              saatDiketuk: () => _buka(context, const HalamanLaporanPendapatan()),
            ),
            const SizedBox(height: 10),
            _Menu(
              ikon: Icons.history,
              judul: 'Aktivitas staff',
              keterangan: 'Siapa mengubah apa dan kapan',
              saatDiketuk: () => _buka(context, const HalamanAktivitasStaf()),
            ),
            const SizedBox(height: 10),
            _Menu(
              ikon: Icons.groups_outlined,
              judul: 'Kelola staff',
              keterangan: 'Aktifkan atau nonaktifkan akun staff',
              saatDiketuk: () => _buka(context, const HalamanKelolaStaf()),
            ),
          ],
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _keluar(context),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

class _Menu extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String keterangan;
  final VoidCallback saatDiketuk;
  const _Menu({
    required this.ikon,
    required this.judul,
    required this.keterangan,
    required this.saatDiketuk,
  });

  @override
  Widget build(BuildContext context) {
    return Kotak(
      saatDiketuk: saatDiketuk,
      isi: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: warnaHijauMuda,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(ikon, color: warnaHijau),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                Text(keterangan,
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }
}
