import 'package:flutter/material.dart';

import '../../komponen/bintang.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Rincian barang: foto, deskripsi, harga, stok, ulasan, tambah ke keranjang.
class DetailBarang extends StatefulWidget {
  final Baris barang;
  final DateTime? mulai;
  final DateTime? selesai;
  final int stok; // stok pada tanggal terpilih, atau stok hari ini
  const DetailBarang({
    super.key,
    required this.barang,
    required this.mulai,
    required this.selesai,
    required this.stok,
  });

  @override
  State<DetailBarang> createState() => _DetailBarangState();
}

class _DetailBarangState extends State<DetailBarang> {
  int _jumlah = 1;
  int _fotoAktif = 0;
  bool _menambah = false;

  Future<Map<String, dynamic>> _ambil() async {
    final id = widget.barang['id'] as int;
    final foto = await LayananPenyewa.fotoBarang(id);
    final ulasan = await LayananPenyewa.ulasanBarang(id);
    final sudah = await LayananPenyewa.jumlahDiKeranjang(id);
    return {'foto': foto, 'ulasan': ulasan, 'sudah': sudah};
  }

  Future<void> _tambah(int sudahDiKeranjang) async {
    final id = widget.barang['id'] as int;
    final total = sudahDiKeranjang + _jumlah;
    if (total > widget.stok) {
      tampilPesan(
        context,
        widget.stok <= 0
            ? 'Stok barang ini habis.'
            : 'Stok hanya ${widget.stok} unit (di keranjang sudah $sudahDiKeranjang).',
        galat: true,
      );
      return;
    }
    setState(() => _menambah = true);
    try {
      await LayananPenyewa.setJumlahKeranjang(id, total);
      await LayananPenyewa.segarkanBadgeKeranjang();
      if (!mounted) return;
      tampilPesan(context, '${widget.barang['nama']} masuk keranjang');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _menambah = false);
        tampilPesan(context, pesanError(e), galat: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.barang;
    final habis = widget.stok <= 0;
    final adaTanggal = widget.mulai != null && widget.selesai != null;

    return Scaffold(
      appBar: AppBar(title: Text(b['nama'] as String)),
      body: PemuatData<Map<String, dynamic>>(
        ambil: _ambil,
        bangun: (context, data, muatUlang) {
          final foto = (data['foto'] as List).cast<Baris>();
          final ulasan = (data['ulasan'] as List).cast<Baris>();
          final sudah = data['sudah'] as int;
          final rating = angka(b['rata_rating']);
          final jumlahUlasan = bulat(b['jumlah_ulasan']);

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    // ---------- Foto ----------
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        height: 240,
                        child: foto.isEmpty
                            ? Container(
                                color: warnaHijauMuda,
                                child: const Center(
                                  child: Icon(Icons.terrain,
                                      size: 64, color: warnaHijau),
                                ),
                              )
                            : Stack(
                                children: [
                                  PageView.builder(
                                    itemCount: foto.length,
                                    onPageChanged: (i) =>
                                        setState(() => _fotoAktif = i),
                                    itemBuilder: (c, i) => Image.network(
                                      LayananPenyewa.alamatFoto(
                                          foto[i]['path'] as String),
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      errorBuilder: (c2, e, s) => Container(
                                        color: warnaHijauMuda,
                                        child: const Icon(Icons.broken_image_outlined),
                                      ),
                                    ),
                                  ),
                                  if (foto.length > 1)
                                    Positioned(
                                      bottom: 10,
                                      left: 0,
                                      right: 0,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: List.generate(
                                          foto.length,
                                          (i) => Container(
                                            width: 7,
                                            height: 7,
                                            margin: const EdgeInsets.symmetric(horizontal: 3),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: i == _fotoAktif
                                                  ? Colors.white
                                                  : Colors.white54,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(b['kategori'] as String,
                        style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 2),
                    Text(b['nama'] as String,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text('${rupiah(angka(b['harga_per_malam']))} / malam',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: warnaHijau)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Bintang(nilai: rating),
                        const SizedBox(width: 6),
                        Text(
                          jumlahUlasan > 0
                              ? '${rating.toStringAsFixed(1)} ($jumlahUlasan ulasan)'
                              : 'Belum ada ulasan',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Kotak(
                      warna: habis ? Colors.red.shade50 : warnaHijauMuda,
                      isi: Row(
                        children: [
                          Icon(habis ? Icons.block : Icons.inventory_2_outlined,
                              color: habis ? Colors.red.shade700 : warnaHijau),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              habis
                                  ? (adaTanggal
                                      ? 'Stok habis pada ${tanggalIndo(widget.mulai!)} - ${tanggalIndo(widget.selesai!)}'
                                      : 'Stok habis')
                                  : adaTanggal
                                      ? 'Tersedia ${widget.stok} unit pada ${tanggalIndo(widget.mulai!)} - ${tanggalIndo(widget.selesai!)}'
                                      : 'Tersedia ${widget.stok} unit hari ini. Pilih tanggal di Katalog untuk stok tepat.',
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const JudulBagian('Rincian'),
                    Text(
                      (b['deskripsi'] as String?)?.isNotEmpty == true
                          ? b['deskripsi'] as String
                          : 'Belum ada deskripsi.',
                      style: const TextStyle(fontSize: 14, height: 1.4),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Barang bisa diambil mulai pukul 17.00 di hari sebelum tanggal sewa. '
                      'Tidak ada jasa antar, barang diambil langsung di toko.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    JudulBagian('Ulasan ($jumlahUlasan)'),
                    if (ulasan.isEmpty)
                      const Text('Belum ada ulasan untuk barang ini.',
                          style: TextStyle(fontSize: 13, color: Colors.grey))
                    else
                      for (final u in ulasan)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Kotak(
                            jarakDalam: const EdgeInsets.all(12),
                            isi: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(u['nama_penyewa'] as String,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13)),
                                    const Spacer(),
                                    Bintang(
                                        nilai: bulat(u['rating']).toDouble(),
                                        ukuran: 14),
                                  ],
                                ),
                                if ((u['komentar'] as String?)?.isNotEmpty == true) ...[
                                  const SizedBox(height: 4),
                                  Text(u['komentar'] as String,
                                      style: const TextStyle(fontSize: 13)),
                                ],
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),

              // ---------- Tombol tambah ke keranjang ----------
              Container(
                padding: EdgeInsets.fromLTRB(
                    20, 12, 20, MediaQuery.of(context).padding.bottom + 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: warnaGaris)),
                ),
                child: Row(
                  children: [
                    Penghitung(
                      nilai: _jumlah,
                      minimal: 1,
                      maksimal: widget.stok > 0 ? widget.stok : 1,
                      saatBerubah: (v) => setState(() => _jumlah = v),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: FilledButton(
                        onPressed: (habis || _menambah) ? null : () => _tambah(sudah),
                        child: _menambah
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white),
                              )
                            : Text(sudah > 0
                                ? 'Tambah ke keranjang ($sudah sudah ada)'
                                : 'Tambah ke keranjang'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
