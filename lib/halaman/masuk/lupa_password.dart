import 'package:flutter/material.dart';

import '../../komponen/umum.dart';
import '../../layanan/layanan_auth.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Reset password lewat kode 6 digit yang dikirim ke Gmail.
///   Langkah 1: masukkan Gmail -> kode dikirim
///   Langkah 2: masukkan kode + password baru
class HalamanLupaPassword extends StatefulWidget {
  final void Function(bool) aturTahan;
  const HalamanLupaPassword({super.key, required this.aturTahan});

  @override
  State<HalamanLupaPassword> createState() => _HalamanLupaPasswordState();
}

class _HalamanLupaPasswordState extends State<HalamanLupaPassword> {
  final _emailC = TextEditingController();
  final _kodeC = TextEditingController();
  final _passwordC = TextEditingController();
  final _ulangiC = TextEditingController();
  bool _langkahKode = false;
  bool _sembunyikan = true;
  bool _memuat = false;

  @override
  void dispose() {
    _emailC.dispose();
    _kodeC.dispose();
    _passwordC.dispose();
    _ulangiC.dispose();
    super.dispose();
  }

  Future<void> _kirimKode() async {
    final email = _emailC.text.trim().toLowerCase();
    if (!email.endsWith('@gmail.com')) {
      tampilPesan(context, 'Masukkan email @gmail.com Anda.', galat: true);
      return;
    }
    setState(() => _memuat = true);
    try {
      await LayananAuth.kirimKodeReset(email);
      if (!mounted) return;
      setState(() {
        _langkahKode = true;
        _memuat = false;
      });
      tampilPesan(context, 'Kode dikirim ke $email. Cek kotak masuk atau Spam.');
    } catch (e) {
      if (mounted) {
        setState(() => _memuat = false);
        tampilPesan(context, pesanError(e), galat: true);
      }
    }
  }

  Future<void> _ubahPassword() async {
    final kode = _kodeC.text.trim();
    if (kode.length < 6) {
      tampilPesan(context, 'Masukkan kode dari email Anda.', galat: true);
      return;
    }
    if (_passwordC.text.length < 6) {
      tampilPesan(context, 'Password baru minimal 6 karakter.', galat: true);
      return;
    }
    if (_passwordC.text != _ulangiC.text) {
      tampilPesan(context, 'Password baru tidak sama.', galat: true);
      return;
    }

    setState(() => _memuat = true);
    // Selama proses, jangan biarkan GerbangAuth pindah ke dashboard
    widget.aturTahan(true);
    try {
      await LayananAuth.ubahPasswordDenganKode(
        email: _emailC.text.trim().toLowerCase(),
        kode: kode,
        passwordBaru: _passwordC.text,
      );
      widget.aturTahan(false);
      if (!mounted) return;
      tampilPesan(context, 'Password berhasil diubah. Silakan login.');
      Navigator.of(context).pop();
    } catch (e) {
      try {
        await LayananAuth.keluar();
      } catch (_) {}
      widget.aturTahan(false);
      if (mounted) {
        setState(() => _memuat = false);
        tampilPesan(context, pesanError(e), galat: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lupa Password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _langkahKode
                  ? 'Masukkan kode 6 digit yang dikirim ke Gmail Anda, lalu buat password baru.'
                  : 'Masukkan Gmail akun Anda. Kami akan mengirim kode konfirmasi 6 digit.',
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 24),
            const LabelIsian('Gmail'),
            TextField(
              controller: _emailC,
              enabled: !_langkahKode,
              keyboardType: TextInputType.emailAddress,
              decoration: dekorasiIsian('namaanda@gmail.com'),
            ),
            if (!_langkahKode) ...[
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _memuat ? null : _kirimKode,
                child: _memuat
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Kirim Kode'),
              ),
            ] else ...[
              const SizedBox(height: 16),
              const LabelIsian('Kode dari email'),
              TextField(
                controller: _kodeC,
                keyboardType: TextInputType.number,
                maxLength: 10,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 6),
                decoration: dekorasiIsian('123456').copyWith(counterText: ''),
              ),
              const SizedBox(height: 16),
              const LabelIsian('Password baru'),
              TextField(
                controller: _passwordC,
                obscureText: _sembunyikan,
                decoration: dekorasiIsian(
                  'Minimal 6 karakter',
                  ikonKanan: IconButton(
                    icon: Icon(
                      _sembunyikan
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _sembunyikan = !_sembunyikan),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const LabelIsian('Ulangi password baru'),
              TextField(
                controller: _ulangiC,
                obscureText: _sembunyikan,
                decoration: dekorasiIsian('Ketik ulang password baru'),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _memuat ? null : _ubahPassword,
                child: _memuat
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Ubah Password'),
              ),
              TextButton(
                onPressed: _memuat
                    ? null
                    : () => setState(() {
                          _langkahKode = false;
                          _kodeC.clear();
                        }),
                child: const Text('Kirim ulang kode / ganti Gmail',
                    style: TextStyle(color: warnaHijau)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
