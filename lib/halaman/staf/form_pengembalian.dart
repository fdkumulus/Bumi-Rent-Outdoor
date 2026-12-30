import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_data.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Form menerima barang kembali: periksa tiap barang (baik / rusak / hilang),
/// catat denda bila ada. Mengembalikan true jika berhasil disimpan.
class FormPengembalian extends StatefulWidget {
  final Baris data;
  const FormPengembalian({super.key, required this.data});

  @override
  State<FormPengembalian> createState() => _FormPengembalianState();
}

class _FormPengembalianState extends State<FormPengembalian> {
  late final Baris _sewa = widget.data['sewa'] as Baris;
  late final List<Baris> _item =
      ((_sewa['sewa_item'] as List?) ?? []).cast<Baris>();
  late final List<Baris> _perpanjangan =
      ((_sewa['perpanjangan_sewa'] as List?) ?? []).cast<Baris>();

  // jumlah baik / rusak / hilang per barang (kunci: id sewa_item)
  late final Map<int, int> _baik = {
    for (final b in _item) b['id'] as int: bulat(b['jumlah'])
  };
  final Map<int, int> _rusak = {};
  final Map<int, int> _hilang = {};

  final _dendaC = TextEditingController();
  final _ketDendaC = TextEditingController();
  final _catatanC = TextEditingController();
  String _jenisDenda = 'terlambat';
  bool _dendaDibayar = true;
  bool _menyimpan = false;

  static const _jenisDendaPilihan = {
    'terlambat': 'Terlambat',
    'kerusakan': 'Kerusakan',
    'kehilangan': 'Kehilangan',
    'lainnya': 'Lainnya',
  };

  @override
  void initState() {
    super.initState();
    // Jika tidak terlambat, jenis denda awal "kerusakan"
    final batas = bacaWaktu(_sewa['batas_kembali'])!;
    if (batas.isAfter(DateTime.now())) _jenisDenda = 'kerusakan';
  }

  @override
  void dispose() {
    _dendaC.dispose();
    _ketDendaC.dispose();
    _catatanC.dispose();
    super.dispose();
  }

  int _jumlahDenda() =>
      int.tryParse(_dendaC.text.replaceAll(RegExp(r'\D'), '')) ?? 0;

  double get _tambahanHari => _perpanjangan
      .where((p) => p['status'] == 'disetujui' && p['sudah_dibayar'] != true)
      .fold<double>(0, (s, p) => s + angka(p['biaya_tambahan']));

  /// Mengubah jumlah rusak/hilang; sisanya otomatis menjadi "baik".
  void _ubah(int idItem, int jumlahTotal, {int? rusak, int? hilang}) {
    final r = rusak ?? (_rusak[idItem] ?? 0);
    final h = hilang ?? (_hilang[idItem] ?? 0);
    if (r + h > jumlahTotal) return;
    setState(() {
      _rusak[idItem] = r;
      _hilang[idItem] = h;
      _baik[idItem] = jumlahTotal - r - h;
    });
  }

  Future<void> _simpan() async {
    final denda = _jumlahDenda();
    if (denda > 0 && _jenisDenda == 'lainnya' && _ketDendaC.text.trim().isEmpty) {
      tampilPesan(context, 'Isi keterangan denda.', galat: true);
      return;
    }

    setState(() => _menyimpan = true);
    try {
      await LayananData.prosesPengembalian(
        sewaId: _sewa['id'] as int,
        item: [
          for (final b in _item)
            {
              'sewa_item_id': b['id'],
              'baik': _baik[b['id'] as int] ?? 0,
              'rusak': _rusak[b['id'] as int] ?? 0,
              'hilang': _hilang[b['id'] as int] ?? 0,
            }
        ],
        denda: denda.toDouble(),
        jenisDenda: _jenisDenda,
        keteranganDenda:
            _ketDendaC.text.trim().isEmpty ? null : _ketDendaC.text.trim(),
        dendaDibayar: _dendaDibayar,
        catatan: _catatanC.text.trim().isEmpty ? null : _catatanC.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _menyimpan = false);
        tampilPesan(context, pesanError(e), galat: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final batas = bacaWaktu(_sewa['batas_kembali'])!;
    final telat = DateTime.now().isAfter(batas);
    final denda = _jumlahDenda();
    final tunaiSekarang = _tambahanHari + (_dendaDibayar ? denda : 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Terima Pengembalian')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          if (telat)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Terlambat ${DateTime.now().difference(batas).inMinutes} menit '
                '(batas ${waktuIndo(batas)}). Catat denda di bawah bila perlu.',
                style: TextStyle(
                    color: Colors.red.shade800,
                    fontSize: 13,
                    fontWeight: FontWeight.w600),
              ),
            ),
          const JudulBagian('Periksa barang'),
          const Text(
            'Atur jumlah yang rusak atau hilang. Sisanya dianggap baik dan '
            'masuk antrean pembersihan.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          for (final b in _item)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Kotak(
                isi: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${b['jumlah']} x ${(b['barang'] as Baris?)?['nama'] ?? '-'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Baik'),
                        Text('${_baik[b['id'] as int]}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, color: warnaHijau)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Rusak'),
                        Penghitung(
                          nilai: _rusak[b['id'] as int] ?? 0,
                          maksimal: bulat(b['jumlah']),
                          saatBerubah: (v) =>
                              _ubah(b['id'] as int, bulat(b['jumlah']), rusak: v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Hilang'),
                        Penghitung(
                          nilai: _hilang[b['id'] as int] ?? 0,
                          maksimal: bulat(b['jumlah']),
                          saatBerubah: (v) =>
                              _ubah(b['id'] as int, bulat(b['jumlah']), hilang: v),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const JudulBagian('Denda (opsional)'),
          const LabelIsian('Besar denda (Rp)'),
          TextField(
            controller: _dendaC,
            keyboardType: TextInputType.number,
            decoration: dekorasiIsian('0'),
            onChanged: (_) => setState(() {}),
          ),
          if (denda > 0) ...[
            const SizedBox(height: 12),
            const LabelIsian('Jenis denda'),
            Wrap(
              spacing: 8,
              children: [
                for (final e in _jenisDendaPilihan.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: _jenisDenda == e.key,
                    selectedColor: warnaHijauMuda,
                    onSelected: (_) => setState(() => _jenisDenda = e.key),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const LabelIsian('Keterangan denda'),
            TextField(
              controller: _ketDendaC,
              decoration: dekorasiIsian('Contoh: terlambat 3 jam'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _dendaDibayar,
              onChanged: (v) => setState(() => _dendaDibayar = v),
              title: const Text('Denda dibayar tunai sekarang',
                  style: TextStyle(fontSize: 14)),
            ),
          ],
          const SizedBox(height: 12),
          const LabelIsian('Catatan pengembalian (opsional)'),
          TextField(
            controller: _catatanC,
            maxLines: 2,
            decoration: dekorasiIsian('Contoh: tenda kotor, kurang 1 pasak'),
          ),
          const SizedBox(height: 16),
          Kotak(
            warna: warnaHijauMuda,
            isi: Column(
              children: [
                if (_tambahanHari > 0)
                  BarisInfo('Tambahan hari (tunai)', rupiah(_tambahanHari)),
                if (denda > 0 && _dendaDibayar)
                  BarisInfo('Denda (tunai)', rupiah(denda)),
                BarisInfo('Uang tunai diterima sekarang', rupiah(tunaiSekarang),
                    tebal: true),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Setelah disimpan, kembalikan KTP asli kepada penyewa.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _menyimpan ? null : _simpan,
            child: _menyimpan
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text('Simpan Pengembalian'),
          ),
        ],
      ),
    );
  }
}
