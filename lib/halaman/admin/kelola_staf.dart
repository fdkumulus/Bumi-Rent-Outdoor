import 'package:flutter/material.dart';

import '../../komponen/dialog.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../model/model.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Daftar staff & admin. Admin bisa mengaktifkan / menonaktifkan akun.
/// Menambah akun staff dilakukan lewat database (lihat petunjuk di halaman).
class HalamanKelolaStaf extends StatelessWidget {
  const HalamanKelolaStaf({super.key});

  Future<void> _ubah(BuildContext context, Baris s, bool aktif,
      Future<void> Function() muatUlang) async {
    final ya = await konfirmasi(
      context,
      judul: aktif ? 'Aktifkan akun?' : 'Nonaktifkan akun?',
      isi: aktif
          ? '${s['nama_lengkap']} bisa login dan bekerja lagi.'
          : '${s['nama_lengkap']} langsung kehilangan semua akses staff.',
      ya: aktif ? 'Aktifkan' : 'Nonaktifkan',
    );
    if (!ya) return;
    try {
      await LayananData.ubahAktifStaf(s['id'] as int, aktif);
      await muatUlang();
    } catch (e) {
      if (context.mounted) tampilPesan(context, pesanError(e), galat: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sayaId = SesiStaf.akun?.id;
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Staff')),
      body: PemuatData<List<Baris>>(
        ambil: LayananData.daftarStaf,
        bangun: (context, daftar, muatUlang) {
          return RefreshIndicator(
            color: warnaHijau,
            onRefresh: muatUlang,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                for (final s in daftar)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Kotak(
                      isi: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: warnaHijauMuda,
                            child: Text(
                              (s['nama_lengkap'] as String).isNotEmpty
                                  ? (s['nama_lengkap'] as String)[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                  color: warnaHijau, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s['nama_lengkap'] as String,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                Text(s['email'] as String,
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.grey)),
                                const SizedBox(height: 4),
                                Lencana(
                                  s['peran'] == 'admin' ? 'Admin' : 'Staff',
                                  s['peran'] == 'admin'
                                      ? Colors.purple.shade600
                                      : warnaHijau,
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: s['aktif'] == true,
                            // Admin tidak bisa menonaktifkan dirinya sendiri
                            onChanged: s['id'] == sayaId
                                ? null
                                : (v) => _ubah(context, s, v, muatUlang),
                          ),
                        ],
                      ),
                    ),
                  ),
                const JudulBagian('Menambah akun staff'),
                Kotak(
                  warna: warnaHijauMuda,
                  isi: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Akun staff dibuat lewat database, bukan dari aplikasi:\n'
                        '1. Staff mendaftar/dibuatkan akun dengan Gmail-nya '
                        '(Supabase: Authentication > Users > Add user).\n'
                        '2. Jalankan di SQL Editor (ganti emailnya):',
                        style: TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const SelectableText(
                          "UPDATE pengguna SET peran = 'staff'\nWHERE email = 'staff1@gmail.com';",
                          style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                        ),
                      ),
                    ],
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
