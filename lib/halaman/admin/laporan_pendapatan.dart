import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Laporan pemasukan (sudah dikurangi refund). Khusus admin.
class HalamanLaporanPendapatan extends StatefulWidget {
  const HalamanLaporanPendapatan({super.key});

  @override
  State<HalamanLaporanPendapatan> createState() =>
      _HalamanLaporanPendapatanState();
}

class _HalamanLaporanPendapatanState extends State<HalamanLaporanPendapatan> {
  static const _periode = [
    ('harian', 'Harian'),
    ('mingguan', 'Mingguan'),
    ('bulanan', 'Bulanan'),
    ('tahunan', 'Tahunan'),
  ];
  String _aktif = 'harian';

  /// Mengubah label dari database menjadi tulisan yang enak dibaca
  String _label(String p) {
    try {
      switch (_aktif) {
        case 'harian':
          return tanggalIndo(DateTime.parse(p));
        case 'mingguan':
          return 'Minggu ${tanggalIndo(DateTime.parse(p))}';
        case 'bulanan':
          final t = tanggalIndo(DateTime.parse('$p-01'));
          return t.substring(t.indexOf(' ') + 1); // "Okt 2026"
        default:
          return 'Tahun $p';
      }
    } catch (_) {
      return p;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Pendapatan')),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: _periode.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text(_periode[i].$2),
                selected: _aktif == _periode[i].$1,
                selectedColor: warnaHijauMuda,
                onSelected: (_) => setState(() => _aktif = _periode[i].$1),
              ),
            ),
          ),
          Expanded(
            child: PemuatData<List<Baris>>(
              key: ValueKey(_aktif),
              ambil: () => LayananData.laporanPendapatan(_aktif),
              bangun: (context, baris, muatUlang) {
                final tampil = baris.take(60).toList();
                final total = tampil.fold<double>(
                    0, (s, r) => s + angka(r['pendapatan_bersih']));
                final terbesar = tampil.fold<double>(
                    1, (m, r) => angka(r['pendapatan_bersih']) > m
                        ? angka(r['pendapatan_bersih'])
                        : m);

                return RefreshIndicator(
                  color: warnaHijau,
                  onRefresh: muatUlang,
                  child: tampil.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            TampilanKosong(
                              ikon: Icons.bar_chart,
                              judul: 'Belum ada pemasukan',
                              keterangan:
                                  'Laporan terisi setelah ada pembayaran yang berhasil.',
                            ),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          children: [
                            Kotak(
                              warna: warnaHijauMuda,
                              isi: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Total pendapatan bersih (data di bawah)',
                                      style: TextStyle(
                                          fontSize: 12, color: Colors.black54)),
                                  const SizedBox(height: 4),
                                  Text(rupiah(total),
                                      style: const TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: warnaHijauTua)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            for (final r in tampil)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Kotak(
                                  isi: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(_label(r['periode'] as String),
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w700)),
                                          ),
                                          Text(rupiah(angka(r['pendapatan_bersih'])),
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  color: warnaHijauTua)),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: (angka(r['pendapatan_bersih']) / terbesar)
                                              .clamp(0.0, 1.0),
                                          minHeight: 6,
                                          color: warnaHijau,
                                          backgroundColor: warnaHijauMuda,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      BarisInfo('DP', rupiah(angka(r['dp']))),
                                      BarisInfo('Pelunasan', rupiah(angka(r['pelunasan']))),
                                      if (angka(r['tambahan_hari']) > 0)
                                        BarisInfo('Tambahan hari',
                                            rupiah(angka(r['tambahan_hari']))),
                                      if (angka(r['denda']) > 0)
                                        BarisInfo('Denda', rupiah(angka(r['denda']))),
                                      if (angka(r['refund_dp']) > 0)
                                        BarisInfo('Refund DP',
                                            '- ${rupiah(angka(r['refund_dp']))}',
                                            warnaNilai: Colors.red.shade700),
                                      BarisInfo('Jumlah transaksi',
                                          '${bulat(r['jumlah_transaksi'])}'),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
