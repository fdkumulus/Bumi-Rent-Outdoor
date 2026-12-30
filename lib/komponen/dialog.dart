import 'package:flutter/material.dart';

import '../pengaturan/konstanta.dart';

/// Dialog Ya / Batal. Mengembalikan true jika dipilih "Ya".
Future<bool> konfirmasi(
  BuildContext context, {
  required String judul,
  required String isi,
  String ya = 'Ya',
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(judul),
      content: Text(isi),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ya),
        ),
      ],
    ),
  );
  return hasil == true;
}

/// Dialog isian teks. Mengembalikan teks, atau null jika dibatalkan.
/// Jika [wajib] true, tombol hanya jalan saat teks tidak kosong.
Future<String?> mintaTeks(
  BuildContext context, {
  required String judul,
  String? petunjuk,
  bool wajib = false,
  String ya = 'Kirim',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _DialogTeks(judul: judul, petunjuk: petunjuk, wajib: wajib, ya: ya),
  );
}

class _DialogTeks extends StatefulWidget {
  final String judul;
  final String? petunjuk;
  final bool wajib;
  final String ya;
  const _DialogTeks({
    required this.judul,
    required this.petunjuk,
    required this.wajib,
    required this.ya,
  });

  @override
  State<_DialogTeks> createState() => _DialogTeksState();
}

class _DialogTeksState extends State<_DialogTeks> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final boleh = !widget.wajib || _c.text.trim().isNotEmpty;
    return AlertDialog(
      title: Text(widget.judul),
      content: TextField(
        controller: _c,
        autofocus: true,
        maxLines: 3,
        minLines: 1,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: widget.petunjuk),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: boleh ? () => Navigator.pop(context, _c.text.trim()) : null,
          child: Text(widget.ya),
        ),
      ],
    );
  }
}

/// Menampilkan foto layar penuh (bisa dicubit untuk memperbesar)
void tampilFotoPenuh(BuildContext context, String alamat) {
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(12),
      child: Stack(
        children: [
          InteractiveViewer(
            child: Image.network(
              alamat,
              fit: BoxFit.contain,
              loadingBuilder: (c, child, p) => p == null
                  ? child
                  : const SizedBox(
                      height: 240,
                      child: Center(
                          child: CircularProgressIndicator(color: warnaHijau)),
                    ),
              errorBuilder: (_, _, _) => const SizedBox(
                height: 200,
                child: Center(
                  child: Text('Foto tidak bisa dimuat',
                      style: TextStyle(color: Colors.white)),
                ),
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(ctx),
            ),
          ),
        ],
      ),
    ),
  );
}
