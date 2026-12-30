import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../model/model.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'detail_sewa.dart';
import 'dialog_kode_booking.dart';

/// Daftar penyewaan menurut status + pencarian lewat kode booking.
class HalamanTransaksi extends StatelessWidget {
  const HalamanTransaksi({super.key});

  static const _filter = [
    ('siap_ambil', 'Siap ambil'),
    ('sedang_disewa', 'Sedang disewa'),
    ('menunggu_dp', 'Menunggu DP'),
    ('selesai', 'Selesai'),
    ('dibatalkan', 'Dibatalkan'),
    ('kedaluwarsa', 'Kedaluwarsa'),
  ];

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
                  child: Text('Transaksi',
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                ),
                FilledButton.icon(
                  onPressed: () => bukaDialogKodeBooking(context),
                  icon: const Icon(Icons.search, size: 18),
                  label: const Text('Kode'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(90, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                ),
              ],
            ),
          ),
          ValueListenableBuilder<String>(
            valueListenable: SesiStaf.filterTransaksi,
            builder: (context, aktif, _) {
              return Expanded(
                child: Column(
                  children: [
                    SizedBox(
                      height: 56,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        scrollDirection: Axis.horizontal,
                        itemCount: _filter.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => ChoiceChip(
                          label: Text(_filter[i].$2),
                          selected: aktif == _filter[i].$1,
                          selectedColor: warnaHijauMuda,
                          onSelected: (_) =>
                              SesiStaf.filterTransaksi.value = _filter[i].$1,
                        ),
                      ),
                    ),
                    Expanded(
                      child: PemuatData<List<Baris>>(
                        key: ValueKey(aktif),
                        ambil: () => LayananData.daftarSewa(aktif),
                        bangun: (context, daftar, muatUlang) {
                          return RefreshIndicator(
                            color: warnaHijau,
                            onRefresh: muatUlang,
                            child: daftar.isEmpty
                                ? ListView(
                                    children: const [
                                      SizedBox(height: 80),
                                      TampilanKosong(
                                        ikon: Icons.inbox_outlined,
                                        judul: 'Tidak ada data',
                                      ),
                                    ],
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                        20, 0, 20, 24),
                                    itemCount: daftar.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (_, i) => _KartuSewa(
                                      data: daftar[i],
                                      saatKembali: muatUlang,
                                    ),
                                  ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _KartuSewa extends StatelessWidget {
  final Baris data;
  final Future<void> Function() saatKembali;
  const _KartuSewa({required this.data, required this.saatKembali});

  @override
  Widget build(BuildContext context) {
    final status = data['status'] as String;
    final kode = data['kode_booking'] as String?;
    final sekarang = DateTime.now();

    String? peringatan;
    Color warnaPeringatan = Colors.red.shade700;
    if (status == 'sedang_disewa' &&
        bacaWaktu(data['batas_kembali'])!.isBefore(sekarang)) {
      peringatan = 'Terlambat kembali';
    } else if (status == 'menunggu_dp') {
      final batas = bacaWaktu(data['batas_bayar_dp'])!;
      if (batas.isBefore(sekarang)) {
        peringatan = 'Batas bayar DP lewat';
      } else {
        peringatan = 'Bayar DP sebelum ${waktuIndo(batas)}';
        warnaPeringatan = Colors.orange.shade800;
      }
    } else if (status == 'siap_ambil') {
      final mulai = bacaWaktu(data['waktu_ambil_mulai'])!;
      if (mulai.isAfter(sekarang)) {
        peringatan = 'Bisa diambil mulai ${waktuIndo(mulai)}';
        warnaPeringatan = Colors.blue.shade700;
      }
    }

    return Kotak(
      saatDiketuk: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => DetailSewa(sewaId: data['id'] as int)),
        );
        await saatKembali();
      },
      isi: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  kode ?? 'Belum ada kode',
                  style: TextStyle(
                    fontSize: kode == null ? 13 : 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: kode == null ? 0 : 3,
                    color: kode == null ? Colors.grey : warnaHijauTua,
                  ),
                ),
              ),
              ChipStatus(status),
            ],
          ),
          const SizedBox(height: 6),
          Text(data['nama_penyewa'] as String,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            '${tanggalIndo(bacaTanggal(data['tanggal_mulai']))} - '
            '${tanggalIndo(bacaTanggal(data['tanggal_selesai']))}  •  '
            '${rupiah(angka(data['total_biaya']))}',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          if (peringatan != null) ...[
            const SizedBox(height: 6),
            Text(peringatan,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: warnaPeringatan)),
          ],
        ],
      ),
    );
  }
}
