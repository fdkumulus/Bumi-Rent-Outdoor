import 'package:flutter/material.dart';
import '../pengaturan/konstanta.dart';

/// Logo Bumi dalam lingkaran putih (file logo berlatar putih).
class LogoBumi extends StatelessWidget {
  final double ukuran;
  const LogoBumi({super.key, required this.ukuran});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipOval(
        child: Padding(
          padding: EdgeInsets.all(ukuran * 0.04),
          child: Image.asset(
            lokasiLogo,
            fit: BoxFit.contain,
            // Kalau file logo tidak ketemu, muncul ikon merah (bukan kosong)
            errorBuilder: (context, error, stack) => Icon(
              Icons.broken_image_outlined,
              color: Colors.red,
              size: ukuran * 0.4,
            ),
          ),
        ),
      ),
    );
  }
}
