import 'package:flutter/material.dart';

import '../../komponen/dialog.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'pembayaran_dp.dart';

/// Keranjang: atur barang & tanggal, lihat estimasi biaya, lalu konfirmasi sewa.
class KeranjangPenyewa extends StatelessWidget {
  final void Function(int) pindahTab;
  const KeranjangPenyewa({super.key, required this.pindahTab});

  Future<Map<String, dynamic>> _ambil() async {
    final keranjang = await LayananPenyewa.keranjang();
    final profil = await LayananPenyewa.profil();
    return {'keranjang': keranjang, 'profil': profil};
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Text('Keranjang',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: PemuatData<Map<String, dynamic>>(
              ambil: _ambil,
              bangun: (context, data, muatUlang) => _IsiKeranjang(
                keranjang: data['keranjang'] as Baris,
                profil: data['profil'] as Baris,
                muatUlang: muatUlang,
                pindahTab: pindahTab,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IsiKeranjang extends StatefulWidget {
  final Baris keranjang;
  final Baris profil;
  final Future<void> Function() muatUlang;
  final void Function(int) pindahTab;
  const _IsiKeranjang({
    required this.keranjang,
    required this.profil,
    required this.muatUlang,
    required this.pindahTab,
  });

  @override
  State<_IsiKeranjang> createState() => _IsiKeranjangState();
}

class _IsiKeranjangState extends State<_IsiKeranjang> {
  bool _sibuk = false;

  List<Baris> get _item => (widget.keranjang['item'] as List).cast<Baris>();
  DateTime? get _mulai => widget.keranjang['tanggal_mulai'] == null
      ? null
      : bacaTanggal(widget.keranjang['tanggal_mulai']);
  DateTime? get _selesai => widget.keranjang['tanggal_selesai'] == null
      ? null
      : bacaTanggal(widget.keranjang['tanggal_selesai']);
  int get _malam => (_mulai != null && _selesai != null)
      ? _selesai!.difference(_mulai!).inDays
      : 0;
  double get _perMalam => _item.fold<double>(
      0,
      (s, r) =>
          s +
          angka((r['barang'] as Baris)['harga_per_malam']) * bulat(r['jumlah']));

  Future<void> _aksi(Future<void> Function() fn) async {
    try {
      await fn();
      await widget.muatUlang();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    }
  }

  Future<void> _pilihTanggal() async {
    final sekarang = DateTime.now();
    final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
    final m = _mulai;
    final s = _selesai;
    final valid = m != null && s != null && !m.isBefore(hariIni);
    final r = await showDateRangePicker(
      context: context,
      firstDate: hariIni,
      lastDate: hariIni.add(const Duration(days: 365)),
      initialDateRange: valid ? DateTimeRange(start: m, end: s) : null,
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
    await _aksi(() => LayananPenyewa.setTanggal(
        widget.keranjang['id'] as int, r.start, r.end));
  }

  Future<void> _konfirmasi() async {
    final m = _mulai;
    final s = _selesai;
    if (m == null || s == null) {
      tampilPesan(context, 'Pilih tanggal sewa dulu.', galat: true);
      return;
    }
    final hariIni = DateTime.now();
    if (m.isBefore(DateTime(hariIni.year, hariIni.month, hariIni.day))) {
      tampilPesan(context, 'Tanggal sewa sudah lewat. Pilih ulang tanggalnya.', galat: true);
      return;
    }

    final total = _perMalam * _malam;
    final dp = (total * persenDpTampil / 100).ceilToDouble();
    final ya = await konfirmasi(
      context,
      judul: 'Konfirmasi penyewaan?',
      isi: 'Tanggal: ${tanggalIndo(m)} - ${tanggalIndo(s)} ($_malam malam)\n'
          'Total sewa: ${rupiah(total)}\n'
          'DP $persenDpTampil%: ${rupiah(dp)} (dibayar lewat QRIS)\n\n'
          'Setelah ini Anda punya waktu terbatas untuk membayar DP. '
          'Jika tidak dibayar, pesanan tidak dianggap.',
      ya: 'Ya, lanjut bayar DP',
    );
    if (!ya || !mounted) return;

    setState(() => _sibuk = true);
    try {
      final id = await LayananPenyewa.buatSewa(m, s);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (c) => PembayaranDp(sewaId: id)),
      );
      await LayananPenyewa.segarkanBadgeKeranjang();
      if (mounted) widget.pindahTab(3); // ke Riwayat
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_item.isEmpty) {
      return Column(
        children: [
          const Spacer(),
          const TampilanKosong(
            ikon: Icons.shopping_cart_outlined,
            judul: 'Keranjang masih kosong',
            keterangan: 'Pilih alat di katalog untuk mulai menyewa.',
          ),
          FilledButton(
            onPressed: () => widget.pindahTab(1),
            style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
            child: const Text('Lihat katalog'),
          ),
          const Spacer(),
        ],
      );
    }

    final status = widget.profil['status_verifikasi'] as String;
    final blacklist = widget.profil['diblacklist'] == true;
    final boleh = status == 'terverifikasi' && !blacklist;
    final total = _perMalam * _malam;
    final dp = (total * persenDpTampil / 100).ceilToDouble();

    String? alasanTerkunci;
    if (blacklist) {
      alasanTerkunci = 'Akun Anda tidak dapat melakukan penyewaan.';
    } else if (status == 'belum_lengkap') {
      alasanTerkunci = 'Lengkapi biodata dan unggah foto KTP di menu Profil dulu.';
    } else if (status == 'menunggu') {
      alasanTerkunci = 'KTP Anda masih diperiksa staff. Tunggu sampai terverifikasi.';
    } else if (status == 'ditolak') {
      alasanTerkunci = 'Verifikasi KTP ditolak. Unggah ulang KTP di menu Profil.';
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        Kotak(
          saatDiketuk: _pilihTanggal,
          isi: Row(
            children: [
              const Icon(Icons.date_range, color: warnaHijau),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  (_mulai != null && _selesai != null)
                      ? '${tanggalIndo(_mulai!)} - ${tanggalIndo(_selesai!)}  ($_malam malam)'
                      : 'Pilih tanggal sewa (ketuk di sini)',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final r in _item)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Kotak(
              jarakDalam: const EdgeInsets.all(12),
              isi: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((r['barang'] as Baris)['nama'] as String,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14)),
                        const SizedBox(height: 2),
                        Text(
                            '${rupiah(angka((r['barang'] as Baris)['harga_per_malam']))} / malam',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                        const SizedBox(height: 8),
                        Penghitung(
                          nilai: bulat(r['jumlah']),
                          minimal: 0,
                          maksimal: 99,
                          saatBerubah: (v) => _aksi(() =>
                              LayananPenyewa.setJumlahKeranjang(
                                  r['barang_id'] as int, v)),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _aksi(() =>
                        LayananPenyewa.setJumlahKeranjang(r['barang_id'] as int, 0)),
                    icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 4),
        Kotak(
          isi: Column(
            children: [
              BarisInfo('Biaya per malam', rupiah(_perMalam)),
              BarisInfo('Jumlah malam', _malam > 0 ? '$_malam' : '-'),
              const Divider(height: 20),
              BarisInfo('Estimasi total', _malam > 0 ? rupiah(total) : '-',
                  tebal: true),
              if (_malam > 0) ...[
                const SizedBox(height: 4),
                BarisInfo('DP $persenDpTampil% (bayar via QRIS)', rupiah(dp),
                    warnaNilai: warnaHijauTua),
                BarisInfo('Sisa (tunai saat ambil)', rupiah(total - dp)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (alasanTerkunci != null)
          Kotak(
            warna: const Color(0xFFFFF4E0),
            saatDiketuk: () => widget.pindahTab(4),
            isi: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Color(0xFFB26A00)),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(alasanTerkunci,
                        style: const TextStyle(fontSize: 13))),
              ],
            ),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: (_sibuk || !boleh) ? null : _konfirmasi,
          child: _sibuk
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.white),
                )
              : const Text('Konfirmasi Sewa & Bayar DP'),
        ),
        const SizedBox(height: 8),
        const Text(
          'Ketersediaan stok dicek ulang saat Anda mengonfirmasi.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }
}
