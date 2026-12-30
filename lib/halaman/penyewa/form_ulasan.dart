import 'package:flutter/material.dart';

import '../../komponen/bintang.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Memberi rating & masukan setelah sewa selesai.
/// Rating untuk pelayanan toko + rating tiap barang yang disewa.
class FormUlasan extends StatefulWidget {
  final int sewaId;
  final List<Baris> barang; // daftar sewa_item
  const FormUlasan({super.key, required this.sewaId, required this.barang});

  @override
  State<FormUlasan> createState() => _FormUlasanState();
}

class _FormUlasanState extends State<FormUlasan> {
  int _ratingToko = 0;
  final _komentarC = TextEditingController();
  final Map<int, int> _ratingBarang = {};
  bool _menyimpan = false;

  /// Satu baris per barang (tanpa duplikat)
  late final List<Baris> _unik = () {
    final lihat = <int>{};
    final hasil = <Baris>[];
    for (final b in widget.barang) {
      final id = b['barang_id'] as int?;
      if (id != null && lihat.add(id)) hasil.add(b);
    }
    return hasil;
  }();

  @override
  void dispose() {
    _komentarC.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    final daftar = <Baris>[];
    if (_ratingToko > 0) {
      daftar.add({
        'barang_id': null,
        'rating': _ratingToko,
        'komentar': _komentarC.text.trim().isEmpty ? null : _komentarC.text.trim(),
      });
    }
    _ratingBarang.forEach((id, r) {
      if (r > 0) daftar.add({'barang_id': id, 'rating': r});
    });
    if (daftar.isEmpty) {
      tampilPesan(context, 'Beri minimal satu rating bintang.', galat: true);
      return;
    }

    setState(() => _menyimpan = true);
    try {
      await LayananPenyewa.kirimUlasan(widget.sewaId, daftar);
      if (!mounted) return;
      tampilPesan(context, 'Terima kasih atas masukan Anda!');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _menyimpan = false);
        tampilPesan(context, pesanError(e), galat: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rating & Masukan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          const Text('Bagaimana pengalaman menyewa Anda?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Kotak(
            isi: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pelayanan toko',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                PilihBintang(
                  nilai: _ratingToko,
                  saatBerubah: (v) => setState(() => _ratingToko = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _komentarC,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: dekorasiIsian('Tulis masukan Anda (opsional)'),
                ),
              ],
            ),
          ),
          if (_unik.isNotEmpty) ...[
            const JudulBagian('Barang yang disewa'),
            for (final b in _unik)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Kotak(
                  isi: Row(
                    children: [
                      Expanded(
                        child: Text(
                            '${(b['barang'] as Map?)?['nama'] ?? 'Barang'}',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      PilihBintang(
                        ukuran: 26,
                        nilai: _ratingBarang[b['barang_id'] as int] ?? 0,
                        saatBerubah: (v) =>
                            setState(() => _ratingBarang[b['barang_id'] as int] = v),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _menyimpan ? null : _kirim,
            child: _menyimpan
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text('Kirim'),
          ),
          const SizedBox(height: 8),
          const Text('Rating hanya bisa dikirim satu kali per pesanan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }
}
