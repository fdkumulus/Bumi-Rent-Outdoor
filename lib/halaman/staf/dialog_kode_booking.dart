import 'package:flutter/material.dart';

import '../../layanan/layanan_data.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'detail_sewa.dart';

/// Meminta kode booking (6 karakter), lalu membuka detail penyewaannya.
Future<void> bukaDialogKodeBooking(BuildContext context) async {
  final kode = await showDialog<String>(
    context: context,
    builder: (_) => const _DialogKode(),
  );
  if (kode == null || !context.mounted) return;
  await cariDanBuka(context, kode);
}

/// Mencari kode booking di database lalu membuka halaman detail.
Future<void> cariDanBuka(BuildContext context, String kode) async {
  try {
    final id = await LayananData.cariKodeBooking(kode);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailSewa(sewaId: id)),
    );
  } catch (e) {
    if (context.mounted) tampilPesan(context, pesanError(e), galat: true);
  }
}

class _DialogKode extends StatefulWidget {
  const _DialogKode();

  @override
  State<_DialogKode> createState() => _DialogKodeState();
}

class _DialogKodeState extends State<_DialogKode> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lengkap = _c.text.trim().length == 6;
    return AlertDialog(
      title: const Text('Kode booking'),
      content: TextField(
        controller: _c,
        autofocus: true,
        maxLength: 6,
        textCapitalization: TextCapitalization.characters,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: 8,
          color: warnaHijauTua,
        ),
        decoration: const InputDecoration(
          hintText: 'ABC123',
          counterText: '',
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (v) {
          if (v.trim().length == 6) Navigator.pop(context, v.trim());
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed:
              lengkap ? () => Navigator.pop(context, _c.text.trim()) : null,
          child: const Text('Cari'),
        ),
      ],
    );
  }
}
