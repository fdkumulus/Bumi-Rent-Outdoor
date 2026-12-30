import 'package:flutter/material.dart';

import '../../komponen/dialog.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';

/// Membatalkan penyewaan. Mengembalikan true jika berhasil dibatalkan.
Future<bool> batalkanSewaDialog(BuildContext context,
    {required int sewaId, required String status}) async {
  final sudahDp = status == 'siap_ambil';
  final ya = await konfirmasi(
    context,
    judul: 'Batalkan penyewaan?',
    isi: sudahDp
        ? 'DP yang sudah dibayar akan dikembalikan sebagian ke akun yang Anda '
            'pakai membayar, sesuai kebijakan toko. Staff akan memprosesnya.'
        : 'Anda belum membayar DP sehingga tidak ada biaya.',
    ya: 'Ya, batalkan',
  );
  if (!ya || !context.mounted) return false;

  final alasan = await mintaTeks(
    context,
    judul: 'Alasan pembatalan',
    petunjuk: 'Boleh dikosongkan',
    ya: 'Batalkan',
  );
  if (alasan == null || !context.mounted) return false;

  try {
    await LayananPenyewa.batalkan(sewaId, alasan.isEmpty ? null : alasan);
    if (context.mounted) {
      tampilPesan(
          context,
          sudahDp
              ? 'Dibatalkan. Pengembalian dana sedang diproses staff.'
              : 'Penyewaan dibatalkan.');
    }
    return true;
  } catch (e) {
    if (context.mounted) tampilPesan(context, pesanError(e), galat: true);
    return false;
  }
}

/// Mengajukan tambah hari sewa. Mengembalikan true jika pengajuan terkirim.
Future<bool> ajukanPerpanjanganDialog(BuildContext context,
    {required int sewaId, required double biayaPerMalam}) async {
  var malam = 1;
  final ya = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: const Text('Tambah hari sewa'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Berapa malam yang ingin ditambah?'),
            const SizedBox(height: 14),
            Center(
              child: Penghitung(
                nilai: malam,
                minimal: 1,
                maksimal: 14,
                saatBerubah: (v) => setD(() => malam = v),
              ),
            ),
            const SizedBox(height: 14),
            Text('Perkiraan biaya tambahan: ${rupiah(biayaPerMalam * malam)}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text(
              'Perlu disetujui staff sesuai ketersediaan barang. '
              'Dibayar tunai saat mengembalikan barang.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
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
            child: const Text('Ajukan'),
          ),
        ],
      ),
    ),
  );
  if (ya != true || !context.mounted) return false;

  try {
    await LayananPenyewa.ajukanPerpanjangan(sewaId, malam);
    if (context.mounted) {
      tampilPesan(context, 'Pengajuan terkirim. Tunggu keputusan staff.');
    }
    return true;
  } catch (e) {
    if (context.mounted) tampilPesan(context, pesanError(e), galat: true);
    return false;
  }
}

/// Jumlah biaya sewa per malam dari daftar sewa_item
double biayaPerMalamDari(List items) {
  var total = 0.0;
  for (final i in items) {
    final m = i as Map<String, dynamic>;
    total += angka(m['harga_per_malam']) * bulat(m['jumlah']);
  }
  return total;
}

/// Hasil embed dari database bisa berupa daftar, satu objek, atau kosong.
/// Fungsi ini selalu mengembalikan daftar supaya mudah dipakai.
List<Map<String, dynamic>> sebagaiDaftar(dynamic v) {
  if (v == null) return [];
  if (v is List) return v.cast<Map<String, dynamic>>();
  return [v as Map<String, dynamic>];
}

/// Ringkasan "2 x Tenda, 1 x Carrier" dari daftar sewa_item
String ringkasBarang(dynamic sewaItem) {
  final daftar = sebagaiDaftar(sewaItem);
  if (daftar.isEmpty) return '-';
  return daftar
      .map((i) => '${i['jumlah']} x ${(i['barang'] as Map?)?['nama'] ?? '-'}')
      .join(', ');
}
