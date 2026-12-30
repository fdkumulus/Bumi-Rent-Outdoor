import 'package:flutter/foundation.dart';

/// Angka yang tampil sebagai lencana di navigasi (diperbarui dari berbagai halaman)
class SesiPenyewa {
  static final ValueNotifier<int> jumlahKeranjang = ValueNotifier<int>(0);
  static final ValueNotifier<int> belumDibaca = ValueNotifier<int>(0);
}
