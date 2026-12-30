import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Jejak perubahan data: siapa, kapan, apa. Khusus admin.
class HalamanAktivitasStaf extends StatelessWidget {
  const HalamanAktivitasStaf({super.key});

  static (String, Color) _aksi(String a) => switch (a) {
        'TAMBAH' => ('Tambah', warnaHijau),
        'UBAH' => ('Ubah', Colors.blue.shade700),
        'HAPUS' => ('Hapus', Colors.red.shade700),
        _ => (a, Colors.grey),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aktivitas Staff')),
      body: PemuatData<List<Baris>>(
        ambil: LayananData.aktivitasStaf,
        bangun: (context, daftar, muatUlang) {
          return RefreshIndicator(
            color: warnaHijau,
            onRefresh: muatUlang,
            child: daftar.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      TampilanKosong(
                        ikon: Icons.history,
                        judul: 'Belum ada aktivitas tercatat',
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: daftar.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final d = daftar[i];
                      final (label, warna) = _aksi(d['aksi'] as String);
                      return Kotak(
                        jarakDalam: const EdgeInsets.all(14),
                        isi: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Lencana(label, warna),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text('${d['tabel']} #${d['data_id'] ?? '-'}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${d['pelaku_nama'] ?? 'Sistem'}'
                              '${d['pelaku_peran'] != null ? ' (${d['pelaku_peran']})' : ''}'
                              '  •  ${waktuIndo(bacaWaktu(d['waktu'])!)}',
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                            if ((d['ringkasan'] as String?)?.isNotEmpty ?? false) ...[
                              const SizedBox(height: 6),
                              Text(d['ringkasan'] as String,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12)),
                            ],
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
