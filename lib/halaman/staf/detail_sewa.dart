import 'package:flutter/material.dart';

import '../../komponen/dialog.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../model/model.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'form_pengembalian.dart';

/// Semua rincian satu penyewaan + tombol aksi sesuai statusnya.
class DetailSewa extends StatelessWidget {
  final int sewaId;
  const DetailSewa({super.key, required this.sewaId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Penyewaan')),
      body: PemuatData<Baris>(
        ambil: () => LayananData.detailSewa(sewaId),
        bangun: (context, data, muatUlang) =>
            _IsiDetail(data: data, muatUlang: muatUlang),
      ),
    );
  }
}

class _IsiDetail extends StatefulWidget {
  final Baris data;
  final Future<void> Function() muatUlang;
  const _IsiDetail({required this.data, required this.muatUlang});

  @override
  State<_IsiDetail> createState() => _IsiDetailState();
}

class _IsiDetailState extends State<_IsiDetail> {
  bool _sibuk = false;

  Baris get _sewa => widget.data['sewa'] as Baris;
  Baris get _pengguna => widget.data['pengguna'] as Baris;
  Baris? get _profil => widget.data['profil'] as Baris?;

  List<Baris> _daftar(String kunci) =>
      ((_sewa[kunci] as List?) ?? []).cast<Baris>();

  /// Menjalankan satu aksi: tampil loading, lalu pesan hasil, lalu muat ulang.
  Future<void> _jalankan(Future<void> Function() aksi, String sukses) async {
    setState(() => _sibuk = true);
    try {
      await aksi();
      if (!mounted) return;
      tampilPesan(context, sukses);
      await widget.muatUlang();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _konfirmasiDp() async {
    final ya = await konfirmasi(
      context,
      judul: 'DP sudah diterima?',
      isi: 'Pastikan uang DP ${rupiah(angka(_sewa['jumlah_dp']))} sudah masuk. '
          'Setelah ini kode booking dibuat dan penyewa mendapat notifikasi.',
      ya: 'Ya, DP masuk',
    );
    if (!ya) return;
    await _jalankan(
        () => LayananData.konfirmasiDp(_sewa['id'] as int), 'DP dikonfirmasi');
  }

  Future<void> _batalkan() async {
    final alasan = await mintaTeks(
      context,
      judul: 'Batalkan penyewaan',
      petunjuk: 'Alasan pembatalan',
      wajib: true,
      ya: 'Batalkan',
    );
    if (alasan == null) return;
    await _jalankan(
        () => LayananData.batalkanSewa(_sewa['id'] as int, alasan),
        'Penyewaan dibatalkan');
  }

  Future<void> _serahkan() async {
    final sisa = angka(_sewa['total_biaya']) - angka(_sewa['jumlah_dp']);
    final admin = SesiStaf.akun?.admin ?? false;
    var abaikan = false;

    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Serahkan barang?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('1. Periksa KTP asli penyewa lalu tahan sebagai jaminan.\n'
                  '2. Terima pelunasan TUNAI ${rupiah(sisa)}.\n'
                  '3. Serahkan barang sesuai daftar.'),
              if (admin)
                CheckboxListTile(
                  value: abaikan,
                  onChanged: (v) => setD(() => abaikan = v ?? false),
                  title: const Text('Abaikan jadwal pengambilan (uji coba)',
                      style: TextStyle(fontSize: 13)),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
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
              child: const Text('Sudah, serahkan'),
            ),
          ],
        ),
      ),
    );
    if (ya != true) return;
    await _jalankan(
      () => LayananData.prosesAmbil(_sewa['id'] as int, abaikanJadwal: abaikan),
      'Barang diserahkan. Status: sedang disewa',
    );
  }

  Future<void> _terimaPengembalian() async {
    final selesai = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => FormPengembalian(data: widget.data)),
    );
    if (selesai == true) {
      if (mounted) {
        tampilPesan(context,
            'Pengembalian dicatat. Barang masuk antrean pembersihan.');
      }
      await widget.muatUlang();
    }
  }

  Future<void> _putuskanPerpanjangan(Baris p, bool setuju) async {
    String? catatan;
    if (!setuju) {
      catatan = await mintaTeks(context,
          judul: 'Tolak perpanjangan', petunjuk: 'Alasan penolakan', wajib: true);
      if (catatan == null) return;
    } else {
      final ya = await konfirmasi(
        context,
        judul: 'Setujui perpanjangan?',
        isi: 'Tambah ${p['tambah_malam']} malam, biaya tambahan '
            '${rupiah(angka(p['biaya_tambahan']))} dibayar tunai saat barang dikembalikan.',
        ya: 'Setujui',
      );
      if (!ya) return;
    }
    await _jalankan(
      () => LayananData.putuskanPerpanjangan(p['id'] as int, setuju, catatan),
      setuju ? 'Perpanjangan disetujui' : 'Perpanjangan ditolak',
    );
  }

  Future<void> _lihatKtp(String path) async {
    try {
      final alamat = await LayananData.alamatKtp(path);
      if (mounted) tampilFotoPenuh(context, alamat);
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    }
  }

  Future<void> _aturBlacklist(bool masukkan) async {
    final alasan = await mintaTeks(
      context,
      judul: masukkan ? 'Masukkan ke daftar hitam' : 'Keluarkan dari daftar hitam',
      petunjuk: 'Alasan',
      wajib: true,
    );
    if (alasan == null) return;
    await _jalankan(
      () => LayananData.aturBlacklist(
          _pengguna['id'] as int, masukkan, alasan, _sewa['id'] as int),
      masukkan ? 'Penyewa masuk daftar hitam' : 'Penyewa dikeluarkan dari daftar hitam',
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = _sewa['status'] as String;
    final item = _daftar('sewa_item');
    final bayar = _daftar('pembayaran');
    final perpanjangan = _daftar('perpanjangan_sewa');
    final denda = _daftar('denda');
    final profil = _profil;

    final total = angka(_sewa['total_biaya']);
    final dp = angka(_sewa['jumlah_dp']);
    final kode = _sewa['kode_booking'] as String?;
    final batasKembali = bacaWaktu(_sewa['batas_kembali'])!;
    final terlambat = status == 'sedang_disewa' && batasKembali.isBefore(DateTime.now());
    final blacklist = profil?['diblacklist'] == true;
    final fotoKtp = profil?['foto_ktp'] as String?;
    final tambahanBelumBayar = perpanjangan
        .where((p) => p['status'] == 'disetujui' && p['sudah_dibayar'] != true)
        .fold<double>(0, (s, p) => s + angka(p['biaya_tambahan']));

    // ---- Ringkasan total yang harus ditanggung pelanggan (untuk validasi) ----
    // Total semua biaya = total sewa + semua tambahan hari yang DISETUJUI + semua denda.
    // Sudah dibayar    = hanya pembayaran berstatus "berhasil".
    final totalTambahan = perpanjangan
        .where((p) => p['status'] == 'disetujui')
        .fold<double>(0, (s, p) => s + angka(p['biaya_tambahan']));
    final totalDenda =
        denda.fold<double>(0, (s, d) => s + angka(d['jumlah']));
    final totalSemuaBiaya = total + totalTambahan + totalDenda;
    final totalSudahDibayar = bayar
        .where((b) => b['status'] == 'berhasil')
        .fold<double>(0, (s, b) => s + angka(b['jumlah']));
    final sisaBayar = totalSemuaBiaya - totalSudahDibayar;
    final tampilRingkasan = status != 'dibatalkan' && status != 'kedaluwarsa';

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            // ---------- Ringkasan ----------
            Kotak(
              warna: warnaHijauMuda,
              isi: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          kode ?? 'Belum ada kode',
                          style: TextStyle(
                            fontSize: kode == null ? 14 : 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: kode == null ? 0 : 6,
                            color: kode == null ? Colors.grey : warnaHijauTua,
                          ),
                        ),
                      ),
                      ChipStatus(status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  BarisInfo('Tanggal sewa',
                      '${tanggalIndo(bacaTanggal(_sewa['tanggal_mulai']))} - ${tanggalIndo(bacaTanggal(_sewa['tanggal_selesai']))}'),
                  BarisInfo('Lama sewa', '${_sewa['jumlah_malam']} malam'), 
                  BarisInfo('Boleh diambil mulai',
                      waktuIndo(bacaWaktu(_sewa['waktu_ambil_mulai'])!)),
                  BarisInfo('Batas kembali', waktuIndo(batasKembali),
                      warnaNilai: terlambat ? Colors.red.shade700 : null),
                  if (status == 'menunggu_dp')
                    BarisInfo('Batas bayar DP',
                        waktuIndo(bacaWaktu(_sewa['batas_bayar_dp'])!)),
                  if (terlambat)
                    BarisInfo(
                      'Terlambat',
                      '${DateTime.now().difference(batasKembali).inMinutes} menit',
                      warnaNilai: Colors.red.shade700,
                    ),
                ],
              ),
            ),

            // ---------- Penyewa ----------
            const JudulBagian('Penyewa'),
            Kotak(
              isi: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BarisInfo('Nama', _pengguna['nama_lengkap'] as String),
                  BarisInfo('Email', _pengguna['email'] as String),
                  BarisInfo('No. HP', (profil?['no_hp'] as String?) ?? '-'),
                  BarisInfo('Alamat', (profil?['alamat'] as String?) ?? '-'),
                  BarisInfo('Usia',
                      profil?['usia'] == null ? '-' : '${profil!['usia']} tahun'),
                  BarisInfo('Verifikasi',
                      (profil?['status_verifikasi'] as String?) ?? '-'),
                  if (blacklist) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'DAFTAR HITAM: ${profil?['alasan_blacklist'] ?? '-'}',
                        style: TextStyle(
                            color: Colors.red.shade800,
                            fontWeight: FontWeight.w700,
                            fontSize: 12),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (fotoKtp != null)
                        OutlinedButton.icon(
                          onPressed: () => _lihatKtp(fotoKtp),
                          icon: const Icon(Icons.badge_outlined, size: 18),
                          label: const Text('Lihat KTP'),
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40)),
                        ),
                      OutlinedButton(
                        onPressed: _sibuk ? null : () => _aturBlacklist(!blacklist),
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            foregroundColor: blacklist ? null : Colors.red.shade700),
                        child: Text(blacklist
                            ? 'Keluarkan dari daftar hitam'
                            : 'Daftar hitam'),
                      ),
                    ],
                  ),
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    '${b['jumlah']} x ${(b['barang'] as Baris?)?['nama'] ?? '-'}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                Text('${rupiah(angka(b['harga_per_malam']))} / malam',
                                    style: const TextStyle(
                                        fontSize: 11, color: Colors.grey)),
                                if (status == 'selesai')
                                  Text(
                                    'Kembali: ${b['jumlah_kembali_baik']} baik, ${b['jumlah_rusak']} rusak, ${b['jumlah_hilang']} hilang',
                                    style: const TextStyle(
                                        fontSize: 11, color: Colors.grey),
                                  ),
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
            const JudulBagian('Biaya'),
            Kotak(
              isi: Column(
                children: [
                  BarisInfo('Total sewa', rupiah(total), tebal: true),
                  BarisInfo('DP (${_sewa['dp_persen']}%)', rupiah(dp)),
                  BarisInfo('Sisa pelunasan (tunai saat ambil)', rupiah(total - dp)),
                  if (tambahanBelumBayar > 0)
                    BarisInfo('Tambahan hari (bayar saat kembali)',
                        rupiah(tambahanBelumBayar)),
                ],
              ),
            ),

            // ---------- Perpanjangan ----------
            if (perpanjangan.isNotEmpty) ...[
              const JudulBagian('Perpanjangan sewa'),
              for (final p in perpanjangan)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Kotak(
                    isi: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '+${p['tambah_malam']} malam • ${rupiah(angka(p['biaya_tambahan']))}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Lencana(
                              p['status'] as String,
                              p['status'] == 'disetujui'
                                  ? warnaHijau
                                  : (p['status'] == 'ditolak'
                                      ? Colors.red.shade700
                                      : Colors.orange.shade800),
                            ),
                          ],
                        ),
                        if (p['status'] == 'diajukan' && status == 'sedang_disewa') ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton(
                                  onPressed: _sibuk
                                      ? null
                                      : () => _putuskanPerpanjangan(p, true),
                                  style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(42)),
                                  child: const Text('Setujui'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _sibuk
                                      ? null
                                      : () => _putuskanPerpanjangan(p, false),
                                  style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(42)),
                                  child: const Text('Tolak'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],

            // ---------- Pembayaran & denda ----------
            if (bayar.isNotEmpty) ...[
              const JudulBagian('Riwayat pembayaran'),
              Kotak(
                isi: Column(
                  children: [
                    for (final b in bayar)
                      BarisInfo(
                        '${b['jenis']} (${b['metode']}) - ${b['status']}',
                        rupiah(angka(b['jumlah'])),
                      ),
                    for (final d in denda)
                      BarisInfo('Denda ${d['jenis']} - ${d['status']}',
                          rupiah(angka(d['jumlah']))),
                  ],
                ),
              ),
            ],

            // ---------- Total yang harus ditanggung pelanggan ----------
            if (tampilRingkasan) ...[
              const JudulBagian('Total yang harus ditanggung pelanggan'),
              Kotak(
                warna: sisaBayar == 0
                    ? warnaHijauMuda
                    : (sisaBayar > 0 ? const Color(0xFFFFF4E0) : const Color(0xFFE8F0FE)),
                isi: Column(
                  children: [
                    BarisInfo('Total sewa', rupiah(total)),
                    if (totalTambahan > 0)
                      BarisInfo('Tambahan hari (disetujui)', rupiah(totalTambahan)),
                    if (totalDenda > 0)
                      BarisInfo('Denda', rupiah(totalDenda)),
                    const Divider(height: 20),
                    BarisInfo('Total semua biaya', rupiah(totalSemuaBiaya),
                        tebal: true),
                    BarisInfo('Sudah dibayar', rupiah(totalSudahDibayar),
                        warnaNilai: warnaHijauTua),
                    const Divider(height: 20),
                    BarisInfo(
                      sisaBayar > 0
                          ? 'Sisa yang harus dibayar'
                          : (sisaBayar < 0 ? 'Kelebihan bayar' : 'Status pembayaran'),
                      sisaBayar == 0 ? 'LUNAS' : rupiah(sisaBayar.abs()),
                      tebal: true,
                      warnaNilai:
                          sisaBayar > 0 ? Colors.red.shade700 : warnaHijauTua,
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Total semua biaya = total sewa + tambahan hari yang disetujui + denda. '
                  '"Sudah dibayar" hanya menghitung pembayaran berstatus berhasil.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
            ],

            // ---------- Aksi ----------
            const SizedBox(height: 20),
            if (status == 'menunggu_dp') ...[
              FilledButton(
                onPressed: _sibuk ? null : _konfirmasiDp,
                child: const Text('Konfirmasi DP Diterima'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _sibuk ? null : _batalkan,
                child: const Text('Batalkan Penyewaan'),
              ),
            ],
            if (status == 'siap_ambil') ...[
              FilledButton(
                onPressed: (_sibuk || blacklist) ? null : _serahkan,
                child: const Text('Serahkan Barang & Terima Pelunasan'),
              ),
              if (blacklist)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Penyewa masuk daftar hitam, barang tidak boleh diserahkan.',
                      style: TextStyle(fontSize: 12, color: Colors.red)),
                ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _sibuk ? null : _batalkan,
                child: const Text('Batalkan (ajukan refund)'),
              ),
            ],
            if (status == 'sedang_disewa')
              FilledButton(
                onPressed: _sibuk ? null : _terimaPengembalian,
                child: const Text('Terima Pengembalian Barang'),
              ),
          ],
        ),
        if (_sibuk)
          const Positioned.fill(
            child: ColoredBox(
              color: Color(0x66FFFFFF),
              child: Center(child: CircularProgressIndicator(color: warnaHijau)),
            ),
          ),
      ],
    );
  }
}
