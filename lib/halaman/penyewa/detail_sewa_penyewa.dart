import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'aksi_sewa.dart';
import 'form_ulasan.dart';
import 'pembayaran_dp.dart';

/// Rincian satu pesanan milik penyewa + tombol aksi sesuai statusnya.
class DetailSewaPenyewa extends StatelessWidget {
  final int sewaId;
  const DetailSewaPenyewa({super.key, required this.sewaId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pesanan')),
      body: PemuatData<Baris>(
        ambil: () => LayananPenyewa.detailSewa(sewaId),
        bangun: (context, data, muatUlang) =>
            _IsiDetail(data: data, muatUlang: muatUlang),
      ),
    );
  }
}

class _IsiDetail extends StatelessWidget {
  final Baris data;
  final Future<void> Function() muatUlang;
  const _IsiDetail({required this.data, required this.muatUlang});

  @override
  Widget build(BuildContext context) {
    final id = data['id'] as int;
    final status = data['status'] as String;
    final kode = data['kode_booking'] as String?;
    final item = sebagaiDaftar(data['sewa_item']);
    final bayar = sebagaiDaftar(data['pembayaran']);
    final perpanjangan = sebagaiDaftar(data['perpanjangan_sewa']);
    final denda = sebagaiDaftar(data['denda']);
    final refund = sebagaiDaftar(data['pengembalian_dana']);
    final sudahUlasan = sebagaiDaftar(data['ulasan']).isNotEmpty;

    final total = angka(data['total_biaya']);
    final dp = angka(data['jumlah_dp']);
    final batasKembali = bacaWaktu(data['batas_kembali'])!;
    final terlambat =
        status == 'sedang_disewa' && batasKembali.isBefore(DateTime.now());
    final batasBayar = bacaWaktu(data['batas_bayar_dp'])!;
    final bisaBayar = status == 'menunggu_dp' && batasBayar.isAfter(DateTime.now());
    final adaPengajuan = perpanjangan.any((p) => p['status'] == 'diajukan');
    final tambahanBelumBayar = perpanjangan
        .where((p) => p['status'] == 'disetujui' && p['sudah_dibayar'] != true)
        .fold<double>(0, (s, p) => s + angka(p['biaya_tambahan']));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
      children: [
        // ---------- Kode & status ----------
        Kotak(
          warna: warnaHijauMuda,
          isi: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      kode ?? 'Pesanan #$id',
                      style: TextStyle(
                        fontSize: kode == null ? 16 : 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: kode == null ? 0 : 6,
                        color: warnaHijauTua,
                      ),
                    ),
                  ),
                  ChipStatus(status),
                ],
              ),
              if (kode != null &&
                  (status == 'siap_ambil' || status == 'sedang_disewa')) ...[
                const SizedBox(height: 4),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Tunjukkan kode ini ke staff saat mengambil barang',
                      style: TextStyle(fontSize: 12, color: Colors.black54)),
                ),
              ],
              const SizedBox(height: 8),
              BarisInfo('Tanggal sewa',
                  '${tanggalIndo(bacaTanggal(data['tanggal_mulai']))} - ${tanggalIndo(bacaTanggal(data['tanggal_selesai']))}'),
              BarisInfo('Lama sewa', '${data['jumlah_malam']} malam'),
              BarisInfo('Boleh diambil mulai',
                  waktuIndo(bacaWaktu(data['waktu_ambil_mulai'])!)),
              BarisInfo('Batas kembali', waktuIndo(batasKembali),
                  warnaNilai: terlambat ? Colors.red.shade700 : null),
              if (terlambat)
                BarisInfo('Status', 'Terlambat, segera kembalikan barang',
                    warnaNilai: Colors.red.shade700),
            ],
          ),
        ),

        // ---------- Barang ----------
        const JudulBagian('Barang disewa'),
        Kotak(
          isi: Column(
            children: [
              for (final b in item)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '${b['jumlah']} x ${(b['barang'] as Map?)?['nama'] ?? '-'}',
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text('${rupiah(angka(b['harga_per_malam']))} / malam',
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                      ),
                      Text(rupiah(angka(b['subtotal'])),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // ---------- Biaya ----------
        const JudulBagian('Rincian biaya'),
        Kotak(
          isi: Column(
            children: [
              BarisInfo('Total sewa', rupiah(total), tebal: true),
              BarisInfo('DP ${data['dp_persen']}% (QRIS)', rupiah(dp)),
              BarisInfo('Pelunasan tunai saat ambil', rupiah(total - dp)),
              if (tambahanBelumBayar > 0)
                BarisInfo('Tambahan hari (bayar saat kembali)',
                    rupiah(tambahanBelumBayar)),
              for (final d in denda)
                BarisInfo('Denda ${d['jenis']} (${d['status']})',
                    rupiah(angka(d['jumlah'])),
                    warnaNilai: Colors.red.shade700),
            ],
          ),
        ),

        // ---------- Pembayaran ----------
        if (bayar.isNotEmpty) ...[
          const JudulBagian('Pembayaran'),
          Kotak(
            isi: Column(
              children: [
                for (final b in bayar)
                  BarisInfo(
                    '${b['jenis']} - ${b['status']}',
                    rupiah(angka(b['jumlah'])),
                  ),
              ],
            ),
          ),
        ],

        // ---------- Refund ----------
        if (refund.isNotEmpty) ...[
          const JudulBagian('Pengembalian dana'),
          Kotak(
            warna: const Color(0xFFE8F0FE),
            isi: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BarisInfo('Jumlah dikembalikan', rupiah(angka(refund.first['jumlah'])),
                    tebal: true),
                BarisInfo(
                    'Status',
                    refund.first['status'] == 'selesai'
                        ? 'Sudah ditransfer ke akun pengirim'
                        : 'Sedang diproses staff'),
              ],
            ),
          ),
        ],

        // ---------- Perpanjangan ----------
        if (perpanjangan.isNotEmpty) ...[
          const JudulBagian('Perpanjangan sewa'),
          for (final p in perpanjangan)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Kotak(
                isi: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('+${p['tambah_malam']} malam',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(rupiah(angka(p['biaya_tambahan'])),
                              style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          if ((p['catatan'] as String?)?.isNotEmpty == true)
                            Text('Catatan staff: ${p['catatan']}',
                                style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                    Lencana(
                      p['status'] == 'disetujui'
                          ? 'Disetujui'
                          : (p['status'] == 'ditolak' ? 'Ditolak' : 'Menunggu'),
                      p['status'] == 'disetujui'
                          ? warnaHijau
                          : (p['status'] == 'ditolak'
                              ? Colors.red.shade700
                              : Colors.orange.shade800),
                    ),
                  ],
                ),
              ),
            ),
        ],

        // ---------- Aksi ----------
        const SizedBox(height: 20),
        if (bisaBayar)
          FilledButton(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (c) => PembayaranDp(sewaId: id)),
              );
              await muatUlang();
            },
            child: const Text('Bayar DP via QRIS'),
          ),
        if (status == 'menunggu_dp' || status == 'siap_ambil') ...[
          if (bisaBayar) const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () async {
              final ok = await batalkanSewaDialog(context, sewaId: id, status: status);
              if (ok) await muatUlang();
            },
            child: const Text('Batalkan Pesanan'),
          ),
        ],
        if (status == 'siap_ambil')
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Ambil barang di toko pada waktu yang ditentukan. Bawa KTP asli (ditahan '
              'sebagai jaminan) dan siapkan pelunasan tunai. Tidak ada jasa antar.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        if (status == 'sedang_disewa') ...[
          FilledButton(
            onPressed: adaPengajuan
                ? null
                : () async {
                    final ok = await ajukanPerpanjanganDialog(context,
                        sewaId: id, biayaPerMalam: biayaPerMalamDari(item));
                    if (ok) await muatUlang();
                  },
            child: Text(adaPengajuan
                ? 'Pengajuan tambah hari menunggu staff'
                : 'Ajukan Tambah Hari'),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Kembalikan barang tepat waktu. Keterlambatan dikenakan sanksi. '
              'KTP asli Anda dikembalikan setelah barang diperiksa.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
        if (status == 'selesai')
          sudahUlasan
              ? const Center(
                  child: Text('Terima kasih, rating Anda sudah terkirim.',
                      style: TextStyle(color: Colors.grey)),
                )
              : FilledButton.icon(
                  onPressed: () async {
                    final ok = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (c) => FormUlasan(sewaId: id, barang: item),
                      ),
                    );
                    if (ok == true) await muatUlang();
                  },
                  icon: const Icon(Icons.star_outline),
                  label: const Text('Beri Rating & Masukan'),
                ),
      ],
    );
  }
}
