import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'aksi_sewa.dart';
import 'detail_sewa_penyewa.dart';
import 'form_ulasan.dart';
import 'pembayaran_dp.dart';

/// Riwayat penyewaan milik akun ini (yang sedang berlangsung dan sebelumnya).
class RiwayatPenyewa extends StatelessWidget {
  const RiwayatPenyewa({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Text('Riwayat Sewa',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: PemuatData<List<Baris>>(
              ambil: LayananPenyewa.riwayat,
              bangun: (context, daftar, muatUlang) {
                return RefreshIndicator(
                  color: warnaHijau,
                  onRefresh: muatUlang,
                  child: daftar.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            TampilanKosong(
                              ikon: Icons.receipt_long_outlined,
                              judul: 'Belum ada riwayat sewa',
                              keterangan: 'Pesanan Anda akan tampil di sini.',
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          itemCount: daftar.length,
                          separatorBuilder: (c, i) => const SizedBox(height: 12),
                          itemBuilder: (c, i) =>
                              _KartuSewa(data: daftar[i], muatUlang: muatUlang),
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

class _KartuSewa extends StatelessWidget {
  final Baris data;
  final Future<void> Function() muatUlang;
  const _KartuSewa({required this.data, required this.muatUlang});

  @override
  Widget build(BuildContext context) {
    final id = data['id'] as int;
    final status = data['status'] as String;
    final kode = data['kode_booking'] as String?;
    final sekarang = DateTime.now();
    final sudahUlasan = sebagaiDaftar(data['ulasan']).isNotEmpty;
    final batasBayar = bacaWaktu(data['batas_bayar_dp'])!;
    final bisaBayar = status == 'menunggu_dp' && batasBayar.isAfter(sekarang);

    String? info;
    var warnaInfo = Colors.grey.shade700;
    if (status == 'menunggu_dp') {
      if (bisaBayar) {
        info = 'Bayar DP sebelum ${waktuIndo(batasBayar)}';
        warnaInfo = Colors.orange.shade800;
      } else {
        info = 'Batas bayar DP lewat, pesanan tidak dianggap';
        warnaInfo = Colors.red.shade700;
      }
    } else if (status == 'siap_ambil') {
      final mulai = bacaWaktu(data['waktu_ambil_mulai'])!;
      info = mulai.isAfter(sekarang)
          ? 'Bisa diambil mulai ${waktuIndo(mulai)}'
          : 'Siap diambil di toko, bawa KTP asli';
      warnaInfo = Colors.blue.shade700;
    } else if (status == 'sedang_disewa') {
      final batas = bacaWaktu(data['batas_kembali'])!;
      info = batas.isBefore(sekarang)
          ? 'Terlambat! Segera kembalikan barang'
          : 'Kembalikan paling lambat ${waktuIndo(batas)}';
      warnaInfo = batas.isBefore(sekarang) ? Colors.red.shade700 : warnaHijau;
    }

    Future<void> buka() async {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (c) => DetailSewaPenyewa(sewaId: id)),
      );
      await muatUlang();
    }

    final tombol = <Widget>[];
    if (bisaBayar) {
      tombol.add(FilledButton(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (c) => PembayaranDp(sewaId: id)),
          );
          await muatUlang();
        },
        style: FilledButton.styleFrom(
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 16)),
        child: const Text('Bayar DP', style: TextStyle(fontSize: 13)),
      ));
    }
    if (status == 'menunggu_dp' || status == 'siap_ambil') {
      tombol.add(OutlinedButton(
        onPressed: () async {
          final ok = await batalkanSewaDialog(context, sewaId: id, status: status);
          if (ok) await muatUlang();
        },
        style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 16)),
        child: const Text('Batal sewa', style: TextStyle(fontSize: 13)),
      ));
    }
    if (status == 'sedang_disewa') {
      tombol.add(OutlinedButton(
        onPressed: () async {
          final ok = await ajukanPerpanjanganDialog(context,
              sewaId: id, biayaPerMalam: biayaPerMalamDari(sebagaiDaftar(data['sewa_item'])));
          if (ok) await muatUlang();
        },
        style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 16)),
        child: const Text('Tambah hari', style: TextStyle(fontSize: 13)),
      ));
    }
    if (status == 'selesai' && !sudahUlasan) {
      tombol.add(FilledButton.icon(
        onPressed: () async {
          final ok = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (c) => FormUlasan(
                sewaId: id,
                barang: sebagaiDaftar(data['sewa_item']),
              ),
            ),
          );
          if (ok == true) await muatUlang();
        },
        icon: const Icon(Icons.star_outline, size: 18),
        label: const Text('Beri rating', style: TextStyle(fontSize: 13)),
        style: FilledButton.styleFrom(
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 16)),
      ));
    }

    return Kotak(
      saatDiketuk: buka,
      isi: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  kode ?? 'Pesanan #$id',
                  style: TextStyle(
                    fontSize: kode == null ? 14 : 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: kode == null ? 0 : 4,
                    color: kode == null ? Colors.black87 : warnaHijauTua,
                  ),
                ),
              ),
              ChipStatus(status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${tanggalIndo(bacaTanggal(data['tanggal_mulai']))} - '
            '${tanggalIndo(bacaTanggal(data['tanggal_selesai']))}  (${data['jumlah_malam']} malam)',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 4),
          Text(ringkasBarang(data['sewa_item']),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 6),
          Text('Total ${rupiah(angka(data['total_biaya']))}',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          if (info != null) ...[
            const SizedBox(height: 6),
            Text(info,
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, color: warnaInfo)),
          ],
          if (tombol.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: tombol),
          ],
        ],
      ),
    );
  }
}
