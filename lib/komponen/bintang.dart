import 'package:flutter/material.dart';

/// Menampilkan rating bintang (hanya tampilan)
class Bintang extends StatelessWidget {
  final double nilai;
  final double ukuran;
  const Bintang({super.key, required this.nilai, this.ukuran = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final IconData ikon;
        if (nilai >= i + 1) {
          ikon = Icons.star;
        } else if (nilai >= i + 0.5) {
          ikon = Icons.star_half;
        } else {
          ikon = Icons.star_border;
        }
        return Icon(ikon, size: ukuran, color: Colors.amber.shade700);
      }),
    );
  }
}

/// Memilih rating 1 sampai 5 dengan mengetuk bintang
class PilihBintang extends StatelessWidget {
  final int nilai;
  final ValueChanged<int> saatBerubah;
  final double ukuran;
  const PilihBintang({
    super.key,
    required this.nilai,
    required this.saatBerubah,
    this.ukuran = 32,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final aktif = nilai >= i + 1;
        return GestureDetector(
          onTap: () => saatBerubah(i + 1),
          child: Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Icon(
              aktif ? Icons.star : Icons.star_border,
              size: ukuran,
              color: Colors.amber.shade700,
            ),
          ),
        );
      }),
    );
  }
}
