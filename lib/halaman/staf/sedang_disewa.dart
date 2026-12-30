import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'detail_sewa.dart';

/// Siapa menyewa apa saat ini. Yang terlambat ditampilkan paling atas.
class HalamanSedangDisewa extends StatelessWidget {
  const HalamanSedangDisewa({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sedang Disewa')),
      body: PemuatData<List<Baris>>(
        ambil: LayananData.sedangDisewa,
        bangun: (context, daftar, muatUlang) {
          return RefreshIndicator(
            color: warnaHijau,
            onRefresh: muatUlang,
            child: daftar.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      TampilanKosong(
                        ikon: Icons.backpack_outlined,
                        judul: 'Tidak ada barang yang sedang disewa',
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: daftar.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final d = daftar[i];
                      final telat = d['terlambat'] == true;
                      final barang = (d['daftar_barang'] as List).cast<String>();
                      return Kotak(
                        saatDiketuk: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) =>
                                    DetailSewa(sewaId: d['sewa_id'] as int)),
                          );
                          await muatUlang();
                        },
                        isi: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(d['penyewa'] as String,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15)),
                                ),
                                if (telat) Lencana('Terlambat', Colors.red.shade700),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Booking ${d['kode_booking'] ?? '-'}  •  ${d['no_hp'] ?? '-'}',
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                            const SizedBox(height: 8),
                            for (final t in barang)
                              Text('• $t', style: const TextStyle(fontSize: 13)),
                            const SizedBox(height: 8),
                            Text(
                              'Kembali paling lambat ${waktuIndo(bacaWaktu(d['batas_kembali'])!)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: telat ? Colors.red.shade700 : Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
