import 'package:flutter/material.dart';

import '../../komponen/dialog.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_auth.dart';
import '../../layanan/layanan_berkas.dart';
import '../../layanan/layanan_data.dart';
import '../../layanan/layanan_penyewa.dart';
import '../../model/model.dart';
import '../../model/sesi_penyewa.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';
import 'info_toko.dart';
import 'notifikasi_penyewa.dart';

/// Profil: biodata, status & foto KTP, notifikasi, info toko, keluar.
class ProfilPenyewa extends StatelessWidget {
  const ProfilPenyewa({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: PemuatData<Baris>(
        ambil: LayananPenyewa.profil,
        bangun: (context, profil, muatUlang) =>
            _IsiProfil(profil: profil, muatUlang: muatUlang),
      ),
    );
  }
}

class _IsiProfil extends StatefulWidget {
  final Baris profil;
  final Future<void> Function() muatUlang;
  const _IsiProfil({required this.profil, required this.muatUlang});

  @override
  State<_IsiProfil> createState() => _IsiProfilState();
}

class _IsiProfilState extends State<_IsiProfil> {
  final _kunci = GlobalKey<FormState>();
  late final TextEditingController _hpC =
      TextEditingController(text: (widget.profil['no_hp'] as String?) ?? '');
  late final TextEditingController _alamatC =
      TextEditingController(text: (widget.profil['alamat'] as String?) ?? '');
  late final TextEditingController _usiaC = TextEditingController(
      text: widget.profil['usia'] == null ? '' : '${widget.profil['usia']}');
  bool _menyimpan = false;
  bool _mengunggah = false;

  @override
  void dispose() {
    _hpC.dispose();
    _alamatC.dispose();
    _usiaC.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_kunci.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _menyimpan = true);
    try {
      await LayananPenyewa.simpanBiodata(
        noHp: _hpC.text.trim(),
        alamat: _alamatC.text.trim(),
        usia: int.parse(_usiaC.text.trim()),
      );
      if (mounted) tampilPesan(context, 'Biodata tersimpan.');
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  Future<void> _unggahKtp() async {
    final foto = await LayananBerkas.pilihFoto(context);
    if (foto == null) return;
    setState(() => _mengunggah = true);
    try {
      await LayananPenyewa.unggahKtp(foto);
      if (!mounted) return;
      tampilPesan(context, 'KTP terkirim. Staff akan memeriksanya.');
      await widget.muatUlang();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    } finally {
      if (mounted) setState(() => _mengunggah = false);
    }
  }

  Future<void> _keluar() async {
    final ya = await konfirmasi(context,
        judul: 'Keluar dari akun?',
        isi: 'Anda perlu login lagi untuk masuk.',
        ya: 'Keluar');
    if (!ya) return;
    SesiPenyewa.jumlahKeranjang.value = 0;
    SesiPenyewa.belumDibaca.value = 0;
    // GerbangAuth otomatis kembali ke halaman login.
    await LayananAuth.keluar();
  }

  (String, Color) _infoStatus(String s) => switch (s) {
        'terverifikasi' => ('Terverifikasi', warnaHijau),
        'menunggu' => ('Menunggu pemeriksaan', Colors.blue.shade700),
        'ditolak' => ('Ditolak', Colors.red.shade700),
        _ => ('Belum lengkap', Colors.orange.shade800),
      };

  @override
  Widget build(BuildContext context) {
    final akun = SesiStaf.akun!;
    final p = widget.profil;
    final status = p['status_verifikasi'] as String;
    final (labelStatus, warnaStatus) = _infoStatus(status);
    final fotoKtp = p['foto_ktp'] as String?;

    return RefreshIndicator(
      color: warnaHijau,
      onRefresh: widget.muatUlang,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const Text('Profil',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Kotak(
            isi: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: warnaHijauMuda,
                  child: Text(
                    akun.nama.isNotEmpty ? akun.nama[0].toUpperCase() : '?',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: warnaHijau),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(akun.nama,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(akun.email,
                          style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ---------- Verifikasi KTP ----------
          const JudulBagian('Verifikasi identitas (KTP)'),
          Kotak(
            isi: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Status',
                          style: TextStyle(fontSize: 13, color: Colors.grey)),
                    ),
                    Lencana(labelStatus, warnaStatus),
                  ],
                ),
                if (status == 'ditolak') ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Alasan: ${p['catatan_verifikasi'] ?? '-'}\nSilakan unggah ulang foto KTP yang jelas.',
                      style: TextStyle(
                          color: Colors.red.shade800,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                if (p['diblacklist'] == true) ...[
                  const SizedBox(height: 10),
                  Text('Akun Anda masuk daftar hitam dan tidak dapat menyewa.',
                      style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ],
                if (fotoKtp != null) ...[
                  const SizedBox(height: 12),
                  PemuatData<String>(
                    key: ValueKey(fotoKtp),
                    ambil: () => LayananPenyewa.alamatKtp(fotoKtp),
                    bangun: (c, url, ulang) => GestureDetector(
                      onTap: () => tampilFotoPenuh(c, url),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          url,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (c2, e, s) => const SizedBox(
                            height: 80,
                            child: Center(child: Text('Foto tidak bisa dimuat')),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _mengunggah ? null : _unggahKtp,
                  icon: _mengunggah
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload_file, size: 18),
                  label: Text(fotoKtp == null ? 'Unggah foto KTP' : 'Ganti foto KTP'),
                ),
              ],
            ),
          ),

          // ---------- Biodata ----------
          const JudulBagian('Biodata'),
          Form(
            key: _kunci,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LabelIsian('Nomor HP'),
                TextFormField(
                  controller: _hpC,
                  keyboardType: TextInputType.phone,
                  decoration: dekorasiIsian('081234567890'),
                  validator: (v) {
                    final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                    return d.length < 9 ? 'Nomor HP tidak valid' : null;
                  },
                ),
                const SizedBox(height: 14),
                const LabelIsian('Alamat'),
                TextFormField(
                  controller: _alamatC,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: dekorasiIsian('Alamat lengkap'),
                  validator: (v) => (v == null || v.trim().length < 8)
                      ? 'Alamat terlalu pendek'
                      : null,
                ),
                const SizedBox(height: 14),
                const LabelIsian('Usia'),
                TextFormField(
                  controller: _usiaC,
                  keyboardType: TextInputType.number,
                  decoration: dekorasiIsian('Contoh: 25'),
                  validator: (v) {
                    final u = int.tryParse((v ?? '').trim());
                    return (u == null || u < 1 || u > 120) ? 'Usia tidak valid' : null;
                  },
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
                      : const Text('Simpan biodata'),
                ),
              ],
            ),
          ),

          // ---------- Menu ----------
          const JudulBagian('Lainnya'),
          Kotak(
            saatDiketuk: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (c) => const NotifikasiPenyewa()),
              );
              await LayananPenyewa.segarkanNotifikasi();
            },
            isi: Row(
              children: [
                const Icon(Icons.notifications_none, color: warnaHijau),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Notifikasi',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
                ValueListenableBuilder<int>(
                  valueListenable: SesiPenyewa.belumDibaca,
                  builder: (c, n, anak) =>
                      n > 0 ? Lencana('$n baru', warnaHijau) : const SizedBox.shrink(),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Kotak(
            saatDiketuk: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (c) => const HalamanInfoToko()),
            ),
            isi: const Row(
              children: [
                Icon(Icons.info_outline, color: warnaHijau),
                SizedBox(width: 12),
                Expanded(
                  child: Text('Info toko & aturan sewa',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
                Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _keluar,
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
            style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
          ),
        ],
      ),
    );
  }
}
