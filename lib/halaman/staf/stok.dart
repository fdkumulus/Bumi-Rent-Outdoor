import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'form_barang.dart';
import 'laporan_kerusakan.dart';

/// Daftar barang + stok. Staff boleh menambah/mengubah stok,
/// menandai barang yang sudah dibersihkan, dan melapor kerusakan.
/// (Harga hanya bisa diubah admin.)
class HalamanStok extends StatefulWidget {
  const HalamanStok({super.key});

  @override
  State<HalamanStok> createState() => _HalamanStokState();
}

class _HalamanStokState extends State<HalamanStok> {
  String _cari = '';
  int _versi = 0; // dinaikkan untuk memuat ulang seluruh daftar

  Future<void> _tambah() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const FormBarang()),
    );
    if (mounted) setState(() => _versi++);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Stok Barang',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                ),
                FilledButton.icon(
                  onPressed: _tambah,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Barang'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(100, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              onChanged: (v) => setState(() => _cari = v),
              decoration: dekorasiIsian('Cari barang...')
                  .copyWith(prefixIcon: const Icon(Icons.search, size: 20)),
            ),
          ),
          Expanded(
            child: PemuatData<List<Baris>>(
              key: ValueKey(_versi),
              ambil: LayananData.daftarBarang,
              bangun: (context, semua, muatUlang) {
                final daftar = semua
                    .where((b) => (b['nama'] as String)
                        .toLowerCase()
                        .contains(_cari.toLowerCase()))
                    .toList();
                return RefreshIndicator(
                  color: warnaHijau,
                  onRefresh: muatUlang,
                  child: daftar.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            TampilanKosong(
                              ikon: Icons.inventory_2_outlined,
                              judul: 'Barang tidak ditemukan',
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          itemCount: daftar.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, i) =>
                              _KartuBarang(b: daftar[i], muatUlang: muatUlang),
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

class _KartuBarang extends StatelessWidget {
  final Baris b;
  final Future<void> Function() muatUlang;
  const _KartuBarang({required this.b, required this.muatUlang});

  Future<void> _edit(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => FormBarang(barang: b)),
    );
    await muatUlang();
  }

  Future<void> _lapor(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => FormLaporanKerusakan(barangId: b['id'] as int)),
    );
  }

  Future<void> _siapDisewa(BuildContext context) async {
    final maks = bulat(b['stok_dibersihkan']);
    var jumlah = maks;
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Tandai siap disewa'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Berapa unit ${b['nama']} yang sudah selesai dibersihkan?'),
              const SizedBox(height: 14),
              Center(
                child: Penghitung(
                  nilai: jumlah,
                  minimal: 1,
                  maksimal: maks,
                  saatBerubah: (v) => setD(() => jumlah = v),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Siap disewa'),
            ),
          ],
        ),
      ),
    );
    if (ya != true) return;
    try {
      await LayananData.tandaiSiapDisewa(b['id'] as int, jumlah);
      if (context.mounted) tampilPesan(context, '$jumlah unit siap disewa lagi');
      await muatUlang();
    } catch (e) {
      if (context.mounted) tampilPesan(context, pesanError(e), galat: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fotos = ((b['foto_barang'] as List?) ?? []).cast<Baris>();
    String? alamat;
    if (fotos.isNotEmpty) {
      final utama =
          fotos.firstWhere((f) => f['utama'] == true, orElse: () => fotos.first);
      alamat = LayananData.alamatFotoBarang(utama['path'] as String);
    }
    final aktif = b['aktif'] == true;
    final dibersihkan = bulat(b['stok_dibersihkan']);
    final namaKategori = (b['kategori'] as Baris?)?['nama'] ?? '-';

    return Kotak(
      saatDiketuk: () => _edit(context),
      jarakDalam: const EdgeInsets.all(12),
      isi: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GambarUrl(alamat: alamat, ukuran: 76),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('$namaKategori',
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey)),
                        ),
                        if (!aktif) Lencana('Nonaktif', Colors.grey.shade700),
                      ],
                    ),
                    Text(b['nama'] as String,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('${rupiah(angka(b['harga_per_malam']))} / malam',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: warnaHijau)),
                    const SizedBox(height: 2),
                    Text(
                      'Total ${b['stok_total']}  •  Dibersihkan $dibersihkan  •  Rusak ${b['stok_rusak']}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (dibersihkan > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilledButton(
                    onPressed: () => _siapDisewa(context),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Text('Siap disewa ($dibersihkan)',
                        style: const TextStyle(fontSize: 12)),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => _lapor(context),
                icon: const Icon(Icons.report_problem_outlined, size: 16),
                label: const Text('Lapor rusak', style: TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
