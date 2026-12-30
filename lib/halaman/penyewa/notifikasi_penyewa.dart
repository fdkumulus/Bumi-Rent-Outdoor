import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Semua notifikasi: KTP disetujui/ditolak, DP diterima, refund, dll.
class NotifikasiPenyewa extends StatelessWidget {
  const NotifikasiPenyewa({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: PemuatData<List<Baris>>(
        ambil: LayananPenyewa.notifikasi,
        bangun: (context, daftar, muatUlang) {
          final adaBelumDibaca = daftar.any((n) => n['dibaca'] != true);
          return RefreshIndicator(
            color: warnaHijau,
            onRefresh: muatUlang,
            child: daftar.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      TampilanKosong(
                        ikon: Icons.notifications_none,
                        judul: 'Belum ada notifikasi',
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    children: [
                      if (adaBelumDibaca)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () async {
                              await LayananPenyewa.tandaiSemuaDibaca();
                              await LayananPenyewa.segarkanNotifikasi();
                              await muatUlang();
                            },
                            child: const Text('Tandai semua dibaca'),
                          ),
                        ),
                      for (final n in daftar)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Kotak(
                            warna: n['dibaca'] == true ? Colors.white : warnaHijauMuda,
                            saatDiketuk: () async {
                              if (n['dibaca'] != true) {
                                await LayananPenyewa.tandaiDibaca(n['id'] as int);
                                await LayananPenyewa.segarkanNotifikasi();
                                await muatUlang();
                              }
                            },
                            isi: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(n['judul'] as String,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    if (n['dibaca'] != true)
                                      const Icon(Icons.circle,
                                          size: 10, color: warnaHijau),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(n['isi'] as String,
                                    style: const TextStyle(fontSize: 13)),
                                const SizedBox(height: 6),
                                Text(waktuIndo(bacaWaktu(n['dibuat_pada'])!),
                                    style: const TextStyle(
                                        fontSize: 11, color: Colors.grey)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}
