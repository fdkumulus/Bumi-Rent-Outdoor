import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Informasi tempat sewa + tata cara & aturan penyewaan.
class HalamanInfoToko extends StatelessWidget {
  const HalamanInfoToko({super.key});

  Future<Map<String, dynamic>> _ambil() async {
    final toko = await LayananPenyewa.infoToko();
    final aturan = await LayananPenyewa.aturanSewa();
    return {'toko': toko, 'aturan': aturan};
  }

  void _salin(BuildContext context, String teks) {
    Clipboard.setData(ClipboardData(text: teks));
    tampilPesan(context, 'Disalin: $teks');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Info Toko & Aturan Sewa')),
      body: PemuatData<Map<String, dynamic>>(
        ambil: _ambil,
        bangun: (context, data, muatUlang) {
          final toko = data['toko'] as Baris?;
          final aturan = (data['aturan'] as List).cast<Baris>();
          return RefreshIndicator(
            color: warnaHijau,
            onRefresh: muatUlang,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                if (toko != null)
                  Kotak(
                    isi: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(toko['nama_toko'] as String,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                        if (toko['deskripsi'] != null) ...[
                          const SizedBox(height: 6),
                          Text(toko['deskripsi'] as String,
                              style: const TextStyle(fontSize: 13)),
                        ],
                        const Divider(height: 24),
                        _Baris(Icons.place_outlined, 'Alamat',
                            (toko['alamat'] as String?) ?? '-'),
                        _Baris(Icons.schedule, 'Jam operasional',
                            (toko['jam_operasional'] as String?) ?? '-'),
                        _Baris(Icons.chat_outlined, 'WhatsApp',
                            (toko['no_whatsapp'] as String?) ?? '-',
                            saatSalin: toko['no_whatsapp'] == null
                                ? null
                                : () => _salin(context, toko['no_whatsapp'] as String)),
                        _Baris(Icons.mail_outline, 'Email',
                            (toko['email_kontak'] as String?) ?? '-'),
                        if (toko['link_peta'] != null)
                          _Baris(Icons.map_outlined, 'Peta',
                              toko['link_peta'] as String,
                              saatSalin: () =>
                                  _salin(context, toko['link_peta'] as String)),
                      ],
                    ),
                  )
                else
                  const Kotak(isi: Text('Info toko be   lum diisi.')),
                const JudulBagian('Tata cara & aturan penyewaan'),
                if (aturan.isEmpty)
                  const Kotak(isi: Text('Belum ada aturan.'))
                else
                  for (final a in aturan)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Kotak(
                        isi: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 13,
                              backgroundColor: warnaHijauMuda,
                              child: Text('${a['urutan']}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: warnaHijau)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(a['judul'] as String,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text(a['isi'] as String,
                                      style: const TextStyle(fontSize: 13)),
                                ],
                              ),
                            ),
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

class _Baris extends StatelessWidget {
  final IconData ikon;
  final String label;
  final String nilai;
  final VoidCallback? saatSalin;
  const _Baris(this.ikon, this.label, this.nilai, {this.saatSalin});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: warnaHijau),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
                Text(nilai, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          if (saatSalin != null)
            IconButton(
              onPressed: saatSalin,
              icon: const Icon(Icons.copy, size: 16),
              tooltip: 'Salin',
            ),
        ],
      ),
    );
  }
}
