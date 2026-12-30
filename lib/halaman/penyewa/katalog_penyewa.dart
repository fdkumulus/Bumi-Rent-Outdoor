import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../komponen/bintang.dart';
import '../../komponen/umum.dart';
import '../../layanan/klien_supabase.dart';
import '../../layanan/layanan_data.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'detail_barang.dart';

/// Katalog alat. Stok diperbarui otomatis (real-time) saat ada perubahan,
/// dan bisa dicek per tanggal sewa.
class KatalogPenyewa extends StatefulWidget {
  const KatalogPenyewa({super.key});

  @override
  State<KatalogPenyewa> createState() => _KatalogPenyewaState();
}

class _KatalogPenyewaState extends State<KatalogPenyewa> {
  List<Baris> _barang = [];
  Baris? _keranjang;
  Map<int, int>? _stokTanggal; // null = belum pilih tanggal
  bool _memuat = true;
  String? _galat;
  String _kataCari = '';
  String _kategori = 'Semua';
  RealtimeChannel? _kanal;

  DateTime? get _mulai => _keranjang?['tanggal_mulai'] == null
      ? null
      : bacaTanggal(_keranjang!['tanggal_mulai']);
  DateTime? get _selesai => _keranjang?['tanggal_selesai'] == null
      ? null
      : bacaTanggal(_keranjang!['tanggal_selesai']);

  @override
  void initState() {
    super.initState();
    _muat();
    _pasangRealtime();
  }

  @override
  void dispose() {
    final k = _kanal;
    if (k != null) supabase.removeChannel(k);
    super.dispose();
  }

  /// Stok berubah di toko -> katalog ikut diperbarui tanpa menarik layar
  void _pasangRealtime() {
    try {
      _kanal = supabase
          .channel('katalog-penyewa')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'barang',
            callback: (payload) {
              if (mounted) _muat(diam: true);
            },
          )
          .subscribe();
    } catch (_) {
      // Real-time gagal tidak apa-apa: tarik layar untuk menyegarkan
    }
  }

  Future<void> _muat({bool diam = false}) async {
    if (!diam) {
      setState(() {
        _memuat = true;
        _galat = null;
      });
    }
    try {
      final keranjang = await LayananPenyewa.keranjang();
      final katalog = await LayananPenyewa.katalog();
      Map<int, int>? stok;
      if (keranjang['tanggal_mulai'] != null && keranjang['tanggal_selesai'] != null) {
        final m = bacaTanggal(keranjang['tanggal_mulai']);
        final s = bacaTanggal(keranjang['tanggal_selesai']);
        if (!m.isBefore(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day))) {
          stok = await LayananPenyewa.stokTanggal(m, s);
        }
      }
      if (!mounted) return;
      setState(() {
        _keranjang = keranjang;
        _barang = katalog;
        _stokTanggal = stok;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      if (!diam) {
        setState(() {
          _galat = pesanError(e);
          _memuat = false;
        });
      }
    }
  }

  Future<void> _pilihTanggal() async {
    final sekarang = DateTime.now();
    final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
    final m = _mulai;
    final s = _selesai;
    final awalValid = m != null && s != null && !m.isBefore(hariIni);

    final r = await showDateRangePicker(
      context: context,
      firstDate: hariIni,
      lastDate: hariIni.add(const Duration(days: 365)),
      initialDateRange: awalValid ? DateTimeRange(start: m, end: s) : null,
      helpText: 'Pilih tanggal sewa dan tanggal kembali',
      saveText: 'Pilih',
    );
    if (r == null || !mounted) return;
    if (!r.end.isAfter(r.start)) {
      tampilPesan(context,
          'Minimal sewa 1 malam. Pilih tanggal kembali setelah tanggal sewa.',
          galat: true);
      return;
    }
    try {
      await LayananPenyewa.setTanggal(_keranjang!['id'] as int, r.start, r.end);
      await _muat(diam: true);
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    }
  }

  int _stokUntuk(Baris b) {
    if (_stokTanggal != null) return _stokTanggal![b['id'] as int] ?? 0;
    return bulat(b['stok_hari_ini']);
  }

  @override
  Widget build(BuildContext context) {
    final kategori = <String>{'Semua', ..._barang.map((b) => b['kategori'] as String)}.toList();
    final tampil = _barang.where((b) {
      final cocokKategori = _kategori == 'Semua' || b['kategori'] == _kategori;
      final cocokCari = (b['nama'] as String)
          .toLowerCase()
          .contains(_kataCari.toLowerCase());
      return cocokKategori && cocokCari;
    }).toList();
    final m = _mulai;
    final s = _selesai;
    final adaTanggal = _stokTanggal != null && m != null && s != null;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Katalog Alat',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Kotak(
                  saatDiketuk: _keranjang == null ? null : _pilihTanggal,
                  jarakDalam:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  isi: Row(
                    children: [
                      const Icon(Icons.date_range, color: warnaHijau),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          (m != null && s != null)
                              ? '${tanggalIndo(m)} - ${tanggalIndo(s)}  (${s.difference(m).inDays} malam)'
                              : 'Pilih tanggal sewa untuk cek stok',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: (m != null && s != null)
                                ? Colors.black87
                                : Colors.grey,
                          ),
                        ),
                      ),
                      const Icon(Icons.edit_calendar_outlined,
                          size: 18, color: Colors.grey),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (v) => setState(() => _kataCari = v),
                  decoration: dekorasiIsian('Cari tenda, carrier, sepatu...')
                      .copyWith(prefixIcon: const Icon(Icons.search, size: 20)),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 54,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              scrollDirection: Axis.horizontal,
              itemCount: kategori.length,
              separatorBuilder: (c, i) => const SizedBox(width: 8),
              itemBuilder: (c, i) => ChoiceChip(
                label: Text(kategori[i]),
                selected: _kategori == kategori[i],
                selectedColor: warnaHijauMuda,
                onSelected: (v) => setState(() => _kategori = kategori[i]),
              ),
            ),
          ),
          Expanded(
            child: _memuat
                ? const Center(child: CircularProgressIndicator(color: warnaHijau))
                : _galat != null
                    ? TampilanGagal(pesan: _galat!, saatCobaLagi: _muat)
                    : tampil.isEmpty
                        ? const TampilanKosong(
                            ikon: Icons.search_off,
                            judul: 'Barang tidak ditemukan',
                          )
                        : RefreshIndicator(
                            color: warnaHijau,
                            onRefresh: _muat,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                              itemCount: tampil.length,
                              separatorBuilder: (c, i) => const SizedBox(height: 10),
                              itemBuilder: (c, i) {
                                final b = tampil[i];
                                return _KartuBarang(
                                  barang: b,
                                  stok: _stokUntuk(b),
                                  adaTanggal: adaTanggal,
                                  saatDiketuk: () async {
                                    await Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (c2) => DetailBarang(
                                          barang: b,
                                          mulai: adaTanggal ? m : null,
                                          selesai: adaTanggal ? s : null,
                                          stok: _stokUntuk(b),
                                        ),
                                      ),
                                    );
                                    await _muat(diam: true);
                                  },
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _KartuBarang extends StatelessWidget {
  final Baris barang;
  final int stok;
  final bool adaTanggal;
  final VoidCallback saatDiketuk;
  const _KartuBarang({
    required this.barang,
    required this.stok,
    required this.adaTanggal,
    required this.saatDiketuk,
  });

  @override
  Widget build(BuildContext context) {
    final foto = barang['foto_utama'] as String?;
    final habis = stok <= 0;
    final rating = angka(barang['rata_rating']);
    final jumlahUlasan = bulat(barang['jumlah_ulasan']);

    return Kotak(
      saatDiketuk: saatDiketuk,
      jarakDalam: const EdgeInsets.all(12),
      isi: Row(
        children: [
          GambarUrl(
            alamat: foto == null ? null : LayananPenyewa.alamatFoto(foto),
            ukuran: 88,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(barang['kategori'] as String,
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
                const SizedBox(height: 2),
                Text(barang['nama'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text('${rupiah(angka(barang['harga_per_malam']))} / malam',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: warnaHijau)),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (jumlahUlasan > 0) ...[
                      Bintang(nilai: rating, ukuran: 13),
                      const SizedBox(width: 4),
                      Text('($jumlahUlasan)',
                          style: const TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        habis
                            ? (adaTanggal ? 'Habis di tanggal ini' : 'Stok habis')
                            : 'Tersedia $stok unit${adaTanggal ? '' : ' hari ini'}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: habis ? Colors.red.shade700 : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
