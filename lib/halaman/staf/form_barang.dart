import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../komponen/dialog.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_berkas.dart';
import '../../layanan/layanan_data.dart';
import '../../model/model.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Tambah barang baru atau ubah barang (nama, kategori, stok, foto).
/// Harga hanya bisa diubah admin (staff hanya boleh mengisi harga saat
/// menambah barang baru).
class FormBarang extends StatefulWidget {
  final Baris? barang;
  const FormBarang({super.key, this.barang});

  @override
  State<FormBarang> createState() => _FormBarangState();
}

class _FormBarangState extends State<FormBarang> {
  final _kunci = GlobalKey<FormState>();
  late final TextEditingController _namaC =
      TextEditingController(text: (widget.barang?['nama'] as String?) ?? '');
  late final TextEditingController _deskripsiC = TextEditingController(
      text: (widget.barang?['deskripsi'] as String?) ?? '');
  late final TextEditingController _hargaC = TextEditingController(
      text: widget.barang == null
          ? ''
          : angka(widget.barang!['harga_per_malam']).round().toString());
  late final TextEditingController _stokC = TextEditingController(
      text: widget.barang == null ? '0' : '${widget.barang!['stok_total']}');

  int? _id;
  int? _kategoriId;
  bool _aktif = true;
  List<Baris> _kategori = [];
  List<Baris> _foto = [];
  bool _menyimpan = false;
  bool _sibukFoto = false;

  bool get _bolehUbahHarga => _id == null || (SesiStaf.akun?.admin ?? false);

  @override
  void initState() {
    super.initState();
    final b = widget.barang;
    if (b != null) {
      _id = b['id'] as int;
      _kategoriId = b['kategori_id'] as int?;
      _aktif = b['aktif'] == true;
      _foto = ((b['foto_barang'] as List?) ?? []).cast<Baris>();
    }
    _muatKategori();
  }

  @override
  void dispose() {
    _namaC.dispose();
    _deskripsiC.dispose();
    _hargaC.dispose();
    _stokC.dispose();
    super.dispose();
  }

  Future<void> _muatKategori() async {
    try {
      final k = await LayananData.daftarKategori();
      if (mounted) setState(() => _kategori = k);
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    }
  }

  Future<void> _kategoriBaru() async {
    final nama = await mintaTeks(context,
        judul: 'Kategori baru', petunjuk: 'Contoh: Perlengkapan Masak', wajib: true, ya: 'Tambah');
    if (nama == null) return;
    try {
      final id = await LayananData.tambahKategori(nama);
      await _muatKategori();
      if (mounted) setState(() => _kategoriId = id);
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    }
  }

  Future<void> _simpan() async {
    if (!_kunci.currentState!.validate()) return;
    if (_kategoriId == null) {
      tampilPesan(context, 'Pilih kategori dulu.', galat: true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _menyimpan = true);
    try {
      final baru = _id == null;
      final harga = double.tryParse(_hargaC.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
      final stok = int.tryParse(_stokC.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
      final id = await LayananData.simpanBarang(
        id: _id,
        nama: _namaC.text.trim(),
        deskripsi:
            _deskripsiC.text.trim().isEmpty ? null : _deskripsiC.text.trim(),
        kategoriId: _kategoriId!,
        harga: harga,
        stokTotal: stok,
        aktif: _aktif,
        kirimHarga: _bolehUbahHarga,
      );
      if (!mounted) return;
      if (baru) {
        setState(() {
          _id = id;
          _menyimpan = false;
        });
        tampilPesan(context, 'Barang tersimpan. Sekarang Anda bisa menambah foto.');
      } else {
        tampilPesan(context, 'Perubahan tersimpan');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _menyimpan = false);
        tampilPesan(context, pesanError(e), galat: true);
      }
    }
  }

  Future<void> _muatFoto() async {
    final semua = await LayananData.daftarBarang();
    final b = semua.firstWhere((x) => x['id'] == _id, orElse: () => {});
    if (mounted) {
      setState(() => _foto = ((b['foto_barang'] as List?) ?? []).cast<Baris>());
    }
  }

  Future<void> _tambahFoto() async {
    final f = await LayananBerkas.pilihFoto(context);
    if (f == null) return;
    setState(() => _sibukFoto = true);
    try {
      await LayananData.tambahFotoBarang(_id!, f, _foto.isEmpty);
      await _muatFoto();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    } finally {
      if (mounted) setState(() => _sibukFoto = false);
    }
  }

  Future<void> _menuFoto(Baris f) async {
    final pilih = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (f['utama'] != true)
              ListTile(
                leading: const Icon(Icons.star_outline),
                title: const Text('Jadikan foto utama'),
                onTap: () => Navigator.pop(context, 'utama'),
              ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: Colors.red.shade700),
              title: const Text('Hapus foto'),
              onTap: () => Navigator.pop(context, 'hapus'),
            ),
          ],
        ),
      ),
    );
    if (pilih == null) return;
    setState(() => _sibukFoto = true);
    try {
      if (pilih == 'utama') {
        await LayananData.jadikanFotoUtama(_id!, f['id'] as int);
      } else {
        await LayananData.hapusFotoBarang(f['id'] as int, f['path'] as String);
      }
      await _muatFoto();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    } finally {
      if (mounted) setState(() => _sibukFoto = false);
    }
  }

  Future<void> _hapusBarang() async {
    final ya = await konfirmasi(
      context,
      judul: 'Hapus barang?',
      isi: 'Barang yang pernah disewa tidak bisa dihapus (nonaktifkan saja).',
      ya: 'Hapus',
    );
    if (!ya) return;
    try {
      await LayananData.hapusBarang(_id!);
      if (mounted) {
        tampilPesan(context, 'Barang dihapus');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final baru = _id == null;
    return Scaffold(
      appBar: AppBar(title: Text(baru ? 'Barang Baru' : 'Ubah Barang')),
      body: Form(
        key: _kunci,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            const LabelIsian('Nama barang'),
            TextFormField(
              controller: _namaC,
              textCapitalization: TextCapitalization.words,
              decoration: dekorasiIsian('Contoh: Tenda Dome 4 Orang'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            const LabelIsian('Kategori'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final k in _kategori)
                  ChoiceChip(
                    label: Text(k['nama'] as String),
                    selected: _kategoriId == k['id'],
                    selectedColor: warnaHijauMuda,
                    onSelected: (_) =>
                        setState(() => _kategoriId = k['id'] as int),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 16),
                  label: const Text('Kategori'),
                  onPressed: _kategoriBaru,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const LabelIsian('Deskripsi'),
            TextFormField(
              controller: _deskripsiC,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: dekorasiIsian('Rincian barang, kelengkapan, dll'),
            ),
            const SizedBox(height: 16),
            const LabelIsian('Harga per malam (Rp)'),
            TextFormField(
              controller: _hargaC,
              enabled: _bolehUbahHarga,
              keyboardType: TextInputType.number,
              // Hanya angka: tanda minus tidak bisa diketik
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: dekorasiIsian('Contoh: 50000'),
              validator: (v) {
                if (!_bolehUbahHarga) return null;
                final h = int.tryParse((v ?? '').trim());
                if (h == null) return 'Harga wajib diisi';
                if (h <= 0) return 'Harga harus lebih dari 0';
                return null;
              },
            ),
            if (!_bolehUbahHarga)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Harga hanya bisa diubah oleh admin.',
                    style: TextStyle(fontSize: 11, color: Colors.grey)),
              ),
            const SizedBox(height: 16),
            const LabelIsian('Stok total (semua unit milik toko)'),
            TextFormField(
              controller: _stokC,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: dekorasiIsian('0'),
              validator: (v) =>
                  int.tryParse((v ?? '').trim()) == null ? 'Stok wajib diisi' : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _aktif,
              onChanged: (v) => setState(() => _aktif = v),
              title: const Text('Tampil di katalog', style: TextStyle(fontSize: 14)),
              subtitle: const Text('Matikan untuk menyembunyikan barang',
                  style: TextStyle(fontSize: 11)),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _menyimpan ? null : _simpan,
              child: _menyimpan
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(baru ? 'Simpan Barang' : 'Simpan Perubahan'),
            ),

            // ---------- Foto ----------
            const JudulBagian('Foto barang'),
            if (baru)
              const Text('Simpan barang dulu, lalu foto bisa ditambahkan.',
                  style: TextStyle(fontSize: 12, color: Colors.grey))
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final f in _foto)
                    GestureDetector(
                      onTap: _sibukFoto ? null : () => _menuFoto(f),
                      child: Stack(
                        children: [
                          GambarUrl(
                            alamat: LayananData.alamatFotoBarang(f['path'] as String),
                            ukuran: 92,
                          ),
                          if (f['utama'] == true)
                            const Positioned(
                              left: 4,
                              top: 4,
                              child: Lencana('Utama', warnaHijau),
                            ),
                        ],
                      ),
                    ),
                  InkWell(
                    onTap: _sibukFoto ? null : _tambahFoto,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: warnaGaris),
                      ),
                      child: _sibukFoto
                          ? const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.5),
                              ),
                            )
                          : const Icon(Icons.add_a_photo_outlined, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            if (!baru) ...[
              const SizedBox(height: 4),
              const Text('Ketuk foto untuk menjadikannya utama atau menghapus.',
                  style: TextStyle(fontSize: 11, color: Colors.grey)),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: _hapusBarang,
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade700),
                child: const Text('Hapus Barang'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
