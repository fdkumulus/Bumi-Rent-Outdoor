import 'package:flutter/material.dart';

import '../pengaturan/alat_bantu.dart';
import '../pengaturan/konstanta.dart';

/// Gaya kotak isian (email, password, dll)
InputDecoration dekorasiIsian(String petunjuk, {Widget? ikonKanan}) {
  return InputDecoration(
    hintText: petunjuk,
    hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
    filled: true,
    fillColor: Colors.white,
    suffixIcon: ikonKanan,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: warnaGaris),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: warnaHijau, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.red.shade400),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
    ),
  );
}

/// Tulisan kecil di atas kotak isian
class LabelIsian extends StatelessWidget {
  final String teks;
  const LabelIsian(this.teks, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          teks,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      );
}

/// Judul bagian, boleh ada tombol di kanan
class JudulBagian extends StatelessWidget {
  final String teks;
  final Widget? kanan;
  const JudulBagian(this.teks, {super.key, this.kanan});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                teks,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            ?kanan,
          ],
        ),
      );
}

/// Kotak putih bersudut membulat (dipakai di semua halaman)
class Kotak extends StatelessWidget {
  final Widget isi;
  final EdgeInsets jarakDalam;
  final VoidCallback? saatDiketuk;
  final Color? warna;
  const Kotak({
    super.key,
    required this.isi,
    this.jarakDalam = const EdgeInsets.all(16),
    this.saatDiketuk,
    this.warna,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: warna ?? Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: warnaGaris),
      ),
      child: InkWell(
        onTap: saatDiketuk,
        child: Padding(padding: jarakDalam, child: isi),
      ),
    );
  }
}

/// Satu baris "label ........ nilai"
class BarisInfo extends StatelessWidget {
  final String label;
  final String nilai;
  final bool tebal;
  final Color? warnaNilai;
  const BarisInfo(this.label, this.nilai,
      {super.key, this.tebal = false, this.warnaNilai});

  @override
  Widget build(BuildContext context) {
    final gaya = TextStyle(
      fontSize: tebal ? 15 : 13,
      fontWeight: tebal ? FontWeight.w800 : FontWeight.w500,
      color: warnaNilai,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(label,
                style: TextStyle(
                    fontSize: tebal ? 15 : 13,
                    color: tebal ? null : Colors.grey.shade700,
                    fontWeight: tebal ? FontWeight.w700 : FontWeight.w400)),
          ),
          Expanded(
            flex: 6,
            child: Text(nilai, textAlign: TextAlign.right, style: gaya),
          ),
        ],
      ),
    );
  }
}

/// Foto dari alamat internet; kalau belum ada tampil ikon tenda
class GambarUrl extends StatelessWidget {
  final String? alamat;
  final double ukuran;
  const GambarUrl({super.key, required this.alamat, this.ukuran = 72});

  Widget _pengganti() => Container(
        color: warnaHijauMuda,
        child: const Icon(Icons.terrain, color: warnaHijau),
      );

  @override
  Widget build(BuildContext context) {
    final a = alamat;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: ukuran,
        height: ukuran,
        child: (a != null && a.startsWith('http'))
            ? Image.network(
                a,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _pengganti(),
              )
            : _pengganti(),
      ),
    );
  }
}

/// Tampilan "belum ada data"
class TampilanKosong extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String? keterangan;
  const TampilanKosong({
    super.key,
    required this.ikon,
    required this.judul,
    this.keterangan,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(judul,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            if (keterangan != null) ...[
              const SizedBox(height: 6),
              Text(keterangan!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tampilan gagal memuat + tombol coba lagi
class TampilanGagal extends StatelessWidget {
  final String pesan;
  final VoidCallback saatCobaLagi;
  const TampilanGagal(
      {super.key, required this.pesan, required this.saatCobaLagi});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(pesan, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: saatCobaLagi,
              style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Label status sewa berwarna
class ChipStatus extends StatelessWidget {
  final String status;
  const ChipStatus(this.status, {super.key});

  static (String, Color) _info(String s) => switch (s) {
        'menunggu_dp' => ('Menunggu DP', Colors.orange.shade800),
        'siap_ambil' => ('Siap Ambil', Colors.blue.shade700),
        'sedang_disewa' => ('Sedang Disewa', warnaHijau),
        'selesai' => ('Selesai', Colors.grey.shade700),
        'dibatalkan' => ('Dibatalkan', Colors.red.shade700),
        'kedaluwarsa' => ('Kedaluwarsa', Colors.grey.shade700),
        _ => (s, Colors.grey),
      };

  @override
  Widget build(BuildContext context) {
    final (label, warna) = _info(status);
    return Lencana(label, warna);
  }
}

/// Label kecil berwarna (dipakai untuk status apa saja)
class Lencana extends StatelessWidget {
  final String teks;
  final Color warna;
  const Lencana(this.teks, this.warna, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        teks,
        style:
            TextStyle(color: warna, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Pengubah angka dengan tombol - dan +
class Penghitung extends StatelessWidget {
  final int nilai;
  final int minimal;
  final int maksimal;
  final ValueChanged<int> saatBerubah;
  const Penghitung({
    super.key,
    required this.nilai,
    required this.saatBerubah,
    this.minimal = 0,
    this.maksimal = 9999,
  });

  Widget _tombol(IconData ikon, VoidCallback? aksi) => InkWell(
        onTap: aksi,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            border: Border.all(color: warnaGaris),
            borderRadius: BorderRadius.circular(8),
            color: aksi == null ? Colors.grey.shade100 : Colors.white,
          ),
          child: Icon(ikon, size: 16),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _tombol(Icons.remove,
            nilai > minimal ? () => saatBerubah(nilai - 1) : null),
        SizedBox(
          width: 36,
          child: Text('$nilai',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        _tombol(
            Icons.add, nilai < maksimal ? () => saatBerubah(nilai + 1) : null),
      ],
    );
  }
}

/// Memuat data dari internet lalu menampilkannya.
///  - menampilkan loading saat pertama kali
///  - menampilkan pesan + tombol "Coba lagi" bila gagal
///  - `bangun` menerima fungsi `muatUlang` untuk menyegarkan data
class PemuatData<T> extends StatefulWidget {
  final Future<T> Function() ambil;
  final Widget Function(BuildContext context, T data,
      Future<void> Function() muatUlang) bangun;
  const PemuatData({super.key, required this.ambil, required this.bangun});

  @override
  State<PemuatData<T>> createState() => _PemuatDataState<T>();
}

class _PemuatDataState<T> extends State<PemuatData<T>> {
  T? _data;
  bool _ada = false;
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final d = await widget.ambil();
      if (!mounted) return;
      setState(() {
        _data = d;
        _ada = true;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = pesanError(e);
        _memuat = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ada) {
      if (_memuat) {
        return const Center(child: CircularProgressIndicator(color: warnaHijau));
      }
      return TampilanGagal(pesan: _galat ?? 'Gagal memuat data', saatCobaLagi: _muat);
    }
    return widget.bangun(context, _data as T, _muat);
  }
}
