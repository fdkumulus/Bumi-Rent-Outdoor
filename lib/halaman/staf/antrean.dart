import 'package:flutter/material.dart';

import '../../komponen/dialog.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_berkas.dart';
import '../../layanan/layanan_data.dart';
import '../../model/model.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'detail_sewa.dart';

/// Pekerjaan yang menunggu staff: verifikasi KTP, refund, perpanjangan.
class HalamanAntrean extends StatelessWidget {
  const HalamanAntrean({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ValueListenableBuilder<String>(
        valueListenable: SesiStaf.segmenAntrean,
        builder: (context, segmen, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Text('Antrean',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'ktp', label: Text('KTP')),
                      ButtonSegment(value: 'refund', label: Text('Refund')),
                      ButtonSegment(
                          value: 'perpanjangan', label: Text('Perpanjang')),
                    ],
                    selected: {segmen},
                    onSelectionChanged: (s) =>
                        SesiStaf.segmenAntrean.value = s.first,
                  ),
                ),
              ),
              Expanded(
                child: PemuatData<List<Baris>>(
                  key: ValueKey(segmen),
                  ambil: () {
                    switch (segmen) {
                      case 'refund':
                        return LayananData.antreanRefund();
                      case 'perpanjangan':
                        return LayananData.antreanPerpanjangan();
                      default:
                        return LayananData.antreanKtp();
                    }
                  },
                  bangun: (context, daftar, muatUlang) {
                    return RefreshIndicator(
                      color: warnaHijau,
                      onRefresh: muatUlang,
                      child: daftar.isEmpty
                          ? ListView(
                              children: const [
                                SizedBox(height: 80),
                                TampilanKosong(
                                  ikon: Icons.task_alt,
                                  judul: 'Antrean kosong',
                                  keterangan: 'Tidak ada yang perlu ditangani.',
                                ),
                              ],
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                              itemCount: daftar.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, i) {
                                final d = daftar[i];
                                switch (segmen) {
                                  case 'refund':
                                    return _KartuRefund(d, muatUlang);
                                  case 'perpanjangan':
                                    return _KartuPerpanjangan(d, muatUlang);
                                  default:
                                    return _KartuKtp(d, muatUlang);
                                }
                              },
                            ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ======================= VERIFIKASI KTP =======================
class _KartuKtp extends StatelessWidget {
  final Baris d;
  final Future<void> Function() muatUlang;
  const _KartuKtp(this.d, this.muatUlang);

  @override
  Widget build(BuildContext context) {
    final pelanggaran = bulat(d['jumlah_pelanggaran']);
    return Kotak(
      saatDiketuk: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DetailVerifikasi(data: d)),
        );
        await muatUlang();
      },
      isi: Row(
        children: [
          const CircleAvatar(
            backgroundColor: warnaHijauMuda,
            child: Icon(Icons.badge_outlined, color: warnaHijau),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d['nama_lengkap'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(d['email'] as String,
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
                if (pelanggaran > 0)
                  Text('$pelanggaran pelanggaran tercatat',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }
}

class DetailVerifikasi extends StatefulWidget {
  final Baris data;
  const DetailVerifikasi({super.key, required this.data});

  @override
  State<DetailVerifikasi> createState() => _DetailVerifikasiState();
}

class _DetailVerifikasiState extends State<DetailVerifikasi> {
  bool _sibuk = false;

  Future<void> _putuskan(bool setuju) async {
    String? catatan;
    if (setuju) {
      final ya = await konfirmasi(
        context,
        judul: 'Setujui identitas?',
        isi: 'Pastikan foto KTP jelas, sesuai dengan nama, dan dapat dipertanggung jawabkan.',
        ya: 'Setujui',
      );
      if (!ya) return;
    } else {
      catatan = await mintaTeks(
        context,
        judul: 'Tolak verifikasi',
        petunjuk: 'Alasan (akan dikirim ke penyewa)',
        wajib: true,
        ya: 'Tolak',
      );
      if (catatan == null) return;
    }

    setState(() => _sibuk = true);
    try {
      await LayananData.verifikasiPenyewa(
          widget.data['pengguna_id'] as int, setuju, catatan);
      if (!mounted) return;
      tampilPesan(context, setuju ? 'Penyewa terverifikasi' : 'Verifikasi ditolak, penyewa diberi alert');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _sibuk = false);
        tampilPesan(context, pesanError(e), galat: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final foto = d['foto_ktp'] as String?;
    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi Identitas')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          Kotak(
            isi: Column(
              children: [
                BarisInfo('Nama', d['nama_lengkap'] as String),
                BarisInfo('Email', d['email'] as String),
                BarisInfo('No. HP', (d['no_hp'] as String?) ?? '-'),
                BarisInfo('Alamat', (d['alamat'] as String?) ?? '-'),
                BarisInfo('Usia', d['usia'] == null ? '-' : '${d['usia']} tahun'),
                BarisInfo('Pelanggaran tercatat', '${bulat(d['jumlah_pelanggaran'])}'),
              ],
            ),
          ),
          const JudulBagian('Foto KTP'),
          if (foto == null)
            const Kotak(isi: Text('Belum ada foto KTP.'))
          else
            PemuatData<String>(
              ambil: () => LayananData.alamatKtp(foto),
              bangun: (context, url, _) => GestureDetector(
                onTap: () => tampilFotoPenuh(context, url),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(
                      height: 160,
                      child: Center(child: Text('Foto tidak bisa dimuat')),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 4),
          const Text('Ketuk foto untuk memperbesar.',
              style: TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _sibuk ? null : () => _putuskan(true),
            child: const Text('Setujui'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _sibuk ? null : () => _putuskan(false),
            child: const Text('Tolak (minta unggah ulang)'),
          ),
        ],
      ),
    );
  }
}

// ======================= REFUND =======================
class _KartuRefund extends StatelessWidget {
  final Baris d;
  final Future<void> Function() muatUlang;
  const _KartuRefund(this.d, this.muatUlang);

  @override
  Widget build(BuildContext context) {
    return Kotak(
      saatDiketuk: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ProsesRefund(data: d)),
        );
        await muatUlang();
      },
      isi: Row(
        children: [
          const CircleAvatar(
            backgroundColor: warnaHijauMuda,
            child: Icon(Icons.payments_outlined, color: warnaHijau),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d['penyewa'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('Booking ${d['kode_booking'] ?? '-'}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          Text(rupiah(angka(d['jumlah'])),
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class ProsesRefund extends StatefulWidget {
  final Baris data;
  const ProsesRefund({super.key, required this.data});

  @override
  State<ProsesRefund> createState() => _ProsesRefundState();
}

class _ProsesRefundState extends State<ProsesRefund> {
  final _catatanC = TextEditingController();
  FotoDipilih? _bukti;
  bool _sibuk = false;

  @override
  void dispose() {
    _catatanC.dispose();
    super.dispose();
  }

  Future<void> _pilih() async {
    final f = await LayananBerkas.pilihFoto(context);
    if (f != null && mounted) setState(() => _bukti = f);
  }

  Future<void> _selesai() async {
    final d = widget.data;
    final ya = await konfirmasi(
      context,
      judul: 'Refund sudah ditransfer?',
      isi: 'Pastikan ${rupiah(angka(d['jumlah']))} sudah dikirim balik ke '
          'rekening/akun yang dipakai membayar DP.',
      ya: 'Sudah ditransfer',
    );
    if (!ya) return;

    setState(() => _sibuk = true);
    try {
      await LayananData.selesaikanRefund(
        d['refund_id'] as int,
        _bukti,
        _catatanC.text.trim().isEmpty ? null : _catatanC.text.trim(),
      );
      if (!mounted) return;
      tampilPesan(context, 'Refund selesai, penyewa diberi notifikasi');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _sibuk = false);
        tampilPesan(context, pesanError(e), galat: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return Scaffold(
      appBar: AppBar(title: const Text('Proses Refund')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          Kotak(
            warna: warnaHijauMuda,
            isi: Column(
              children: [
                BarisInfo('Penyewa', d['penyewa'] as String),
                BarisInfo('Kode booking', '${d['kode_booking'] ?? '-'}'),
                BarisInfo('Referensi pembayaran DP',
                    '${d['referensi_pembayaran'] ?? '-'}'),
                BarisInfo('Alasan batal', '${d['alasan'] ?? '-'}'),
                const Divider(height: 20),
                BarisInfo('Transfer balik', rupiah(angka(d['jumlah'])), tebal: true),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Kirim ke rekening/akun yang sama dengan pengirim DP (asal pembayaran).',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const JudulBagian('Bukti transfer (opsional)'),
          InkWell(
            onTap: _pilih,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 160,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: warnaGaris),
              ),
              child: _bukti == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined,
                            size: 36, color: Colors.grey),
                        SizedBox(height: 6),
                        Text('Ketuk untuk memilih foto',
                            style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    )
                  : Image.memory(_bukti!.bytes, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),
          const LabelIsian('Catatan (opsional)'),
          TextField(
            controller: _catatanC,
            maxLines: 2,
            decoration: dekorasiIsian('Contoh: ditransfer via m-banking'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _sibuk ? null : _selesai,
            child: _sibuk
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text('Tandai Sudah Ditransfer'),
          ),
        ],
      ),
    );
  }
}

// ======================= PERPANJANGAN =======================
class _KartuPerpanjangan extends StatelessWidget {
  final Baris d;
  final Future<void> Function() muatUlang;
  const _KartuPerpanjangan(this.d, this.muatUlang);

  @override
  Widget build(BuildContext context) {
    return Kotak(
      saatDiketuk: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => DetailSewa(sewaId: d['sewa_id'] as int)),
        );
        await muatUlang();
      },
      isi: Row(
        children: [
          const CircleAvatar(
            backgroundColor: warnaHijauMuda,
            child: Icon(Icons.more_time, color: warnaHijau),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Booking ${d['kode_booking'] ?? '-'}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('Tambah ${d['tambah_malam']} malam',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          Text(rupiah(angka(d['biaya_tambahan'])),
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
