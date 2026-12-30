import 'package:flutter/material.dart';

import '../../komponen/logo.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_auth.dart';
import '../../layanan/layanan_berkas.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Pendaftaran penyewa: nama, Gmail, password, no HP, alamat, usia, foto KTP.
/// KTP diperiksa staff sebelum akun bisa dipakai menyewa.
class HalamanDaftar extends StatefulWidget {
  /// Dari GerbangAuth: menahan halaman login agar animasi peralihan bisa tampil
  final void Function(bool) aturTahan;
  const HalamanDaftar({super.key, required this.aturTahan});

  @override
  State<HalamanDaftar> createState() => _HalamanDaftarState();
}

class _HalamanDaftarState extends State<HalamanDaftar> {
  final _kunciForm = GlobalKey<FormState>();
  final _namaC = TextEditingController();
  final _emailC = TextEditingController();
  final _passwordC = TextEditingController();
  final _ulangiC = TextEditingController();
  final _hpC = TextEditingController();
  final _alamatC = TextEditingController();
  final _usiaC = TextEditingController();
  FotoDipilih? _ktp;
  bool _sembunyikan = true;
  bool _memuat = false;

  @override
  void dispose() {
    _namaC.dispose();
    _emailC.dispose();
    _passwordC.dispose();
    _ulangiC.dispose();
    _hpC.dispose();
    _alamatC.dispose();
    _usiaC.dispose();
    super.dispose();
  }

  Future<void> _pilihKtp() async {
    final f = await LayananBerkas.pilihFoto(context);
    if (f != null && mounted) setState(() => _ktp = f);
  }

  Future<void> _daftar() async {
    if (_memuat || !_kunciForm.currentState!.validate()) return;
    if (_ktp == null) {
      tampilPesan(context, 'Foto KTP wajib diunggah sebagai jaminan.', galat: true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _memuat = true);
    // Minta GerbangAuth menahan halaman login (supaya peralihan bisa diputar)
    widget.aturTahan(true);
    try {
      final hasil = await LayananAuth.daftar(
        nama: _namaC.text.trim(),
        email: _emailC.text.trim().toLowerCase(),
        password: _passwordC.text,
        noHp: _hpC.text.trim(),
        alamat: _alamatC.text.trim(),
        usia: int.parse(_usiaC.text.trim()),
      );
      if (!mounted) {
        widget.aturTahan(false);
        return;
      }

      if (hasil.session != null) {
        // Sudah login otomatis: akun dimuat, lalu unggah KTP.
        await LayananAuth.periksaAkses();
        String? catatan;
        try {
          await LayananPenyewa.unggahKtp(_ktp!);
        } catch (_) {
          catatan = 'Akun dibuat, tetapi foto KTP gagal diunggah. '
              'Unggah ulang lewat menu Profil.';
        }
        if (!mounted) {
          widget.aturTahan(false);
          return;
        }
        if (catatan != null) tampilPesan(context, catatan, galat: true);
        // Kembali ke halaman login yang memutar animasi peralihan.
        Navigator.of(context).pop(true);
        return;
      }

      // Supabase meminta konfirmasi email dulu.
      widget.aturTahan(false);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Cek email Anda'),
          content: Text(
            'Kami mengirim tautan konfirmasi ke ${_emailC.text.trim()}. '
            'Buka tautan itu, lalu login. Setelah login, unggah foto KTP '
            'lewat menu Profil.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      widget.aturTahan(false);
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Form(
          key: _kunciForm,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LogoBumi(ukuran: 72),
              const SizedBox(height: 20),
              const Text('Buat Akun',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              const Text(
                  'Isi data lengkap. Staff akan memeriksa KTP Anda sebelum Anda bisa menyewa.',
                  style: TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 24),
              const LabelIsian('Nama lengkap'),
              TextFormField(
                controller: _namaC,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: dekorasiIsian('Sesuai KTP'),
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Nama minimal 3 karakter'
                    : null,
              ),
              const SizedBox(height: 16),
              const LabelIsian('Gmail'),
              TextFormField(
                controller: _emailC,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: dekorasiIsian('namaanda@gmail.com'),
                validator: (v) {
                  final e = (v ?? '').trim().toLowerCase();
                  if (e.isEmpty) return 'Gmail wajib diisi';
                  if (!e.endsWith('@gmail.com')) {
                    return 'Hanya email @gmail.com yang diterima';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const LabelIsian('Password'),
              TextFormField(
                controller: _passwordC,
                obscureText: _sembunyikan,
                textInputAction: TextInputAction.next,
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
                validator: (v) =>
                    (v == null || v.length < 6) ? 'Minimal 6 karakter' : null,
              ),
              const SizedBox(height: 16),
              const LabelIsian('Ulangi password'),
              TextFormField(
                controller: _ulangiC,
                obscureText: _sembunyikan,
                textInputAction: TextInputAction.next,
                decoration: dekorasiIsian('Ketik ulang password'),
                validator: (v) =>
                    v != _passwordC.text ? 'Password tidak sama' : null,
              ),
              const SizedBox(height: 16),
              const LabelIsian('Nomor HP'),
              TextFormField(
                controller: _hpC,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: dekorasiIsian('081234567890'),
                validator: (v) {
                  final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                  return d.length < 9 ? 'Nomor HP tidak valid' : null;
                },
              ),
              const SizedBox(height: 16),
              const LabelIsian('Alamat'),
              TextFormField(
                controller: _alamatC,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: dekorasiIsian('Alamat lengkap sesuai tempat tinggal'),
                validator: (v) => (v == null || v.trim().length < 8)
                    ? 'Alamat terlalu pendek'
                    : null,
              ),
              const SizedBox(height: 16),
              const LabelIsian('Usia'),
              TextFormField(
                controller: _usiaC,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                decoration: dekorasiIsian('Contoh: 25'),
                validator: (v) {
                  final u = int.tryParse((v ?? '').trim());
                  if (u == null || u < 1 || u > 120) return 'Usia tidak valid';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const LabelIsian('Foto KTP (jaminan identitas)'),
              InkWell(
                onTap: _pilihKtp,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 170,
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: warnaGaris),
                  ),
                  child: _ktp == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.badge_outlined,
                                size: 38, color: Colors.grey),
                            SizedBox(height: 6),
                            Text('Ketuk untuk memotret / memilih foto KTP',
                                style:
                                    TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        )
                      : Image.memory(_ktp!.bytes, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pastikan foto jelas dan terbaca. KTP asli tetap ditahan toko saat pengambilan barang.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _memuat ? null : _daftar,
                child: _memuat
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Daftar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
