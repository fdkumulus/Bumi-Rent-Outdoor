import 'package:flutter/material.dart';

import '../../komponen/dialog.dart';
import '../../komponen/umum.dart';
import '../../layanan/layanan_berkas.dart';
import '../../layanan/layanan_data.dart';
import '../../model/model.dart';
import '../../pengaturan/alat_bantu.dart';
import '../../pengaturan/konstanta.dart';

/// Status laporan kerusakan:
///   dilaporkan -> menunggu tinjauan admin (stok belum berubah)
///   ditinjau   -> disetujui admin, barang ditarik untuk perbaikan (stok SUDAH berkurang)
///   selesai    -> sudah diperbaiki, dikembalikan ke stok
///   ditolak    -> admin menolak laporan (stok tidak berubah)
(String, Color) _infoStatus(String s) => switch (s) {
      'dilaporkan' => ('Menunggu tinjauan', Colors.orange.shade800),
      'ditinjau' => ('Dalam perbaikan', Colors.blue.shade700),
      'selesai' => ('Sudah diperbaiki', warnaHijau),
      'ditolak' => ('Ditolak', Colors.red.shade700),
      _ => (s, Colors.grey),
    };

/// Daftar laporan kerusakan. Staff membuat laporan (wajib foto bukti),
/// admin meninjau, menarik barang untuk perbaikan, lalu mengembalikannya ke stok.
class HalamanLaporanKerusakan extends StatefulWidget {
  const HalamanLaporanKerusakan({super.key});

  @override
  State<HalamanLaporanKerusakan> createState() =>
      _HalamanLaporanKerusakanState();
}

class _HalamanLaporanKerusakanState extends State<HalamanLaporanKerusakan> {
  int _versi = 0;
  String _filter = 'semua';

  static const _filterPilihan = [
    ('semua', 'Semua'),
    ('dilaporkan', 'Menunggu'),
    ('ditinjau', 'Dalam perbaikan'),
    ('selesai', 'Diperbaiki'),
    ('ditolak', 'Ditolak'),
  ];

  Future<void> _buat() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (c) => const FormLaporanKerusakan()),
    );
    if (mounted) setState(() => _versi++);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Kerusakan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _buat,
        backgroundColor: warnaHijau,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Buat laporan'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: _filterPilihan.length,
              separatorBuilder: (c, i) => const SizedBox(width: 8),
              itemBuilder: (c, i) => ChoiceChip(
                label: Text(_filterPilihan[i].$2),
                selected: _filter == _filterPilihan[i].$1,
                selectedColor: warnaHijauMuda,
                onSelected: (v) => setState(() => _filter = _filterPilihan[i].$1),
              ),
            ),
          ),
          Expanded(
            child: PemuatData<List<Baris>>(
              key: ValueKey(_versi),
              ambil: LayananData.daftarKerusakan,
              bangun: (context, semua, muatUlang) {
                final daftar = _filter == 'semua'
                    ? semua
                    : semua.where((d) => d['status'] == _filter).toList();
                return RefreshIndicator(
                  color: warnaHijau,
                  onRefresh: muatUlang,
                  child: daftar.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            TampilanKosong(
                              ikon: Icons.build_circle_outlined,
                              judul: 'Tidak ada laporan',
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 90),
                          itemCount: daftar.length,
                          separatorBuilder: (c, i) => const SizedBox(height: 10),
                          itemBuilder: (c, i) {
                            final d = daftar[i];
                            final status = d['status'] as String;
                            final (label, warna) = _infoStatus(status);
                            return Kotak(
                              saatDiketuk: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (c2) => DetailKerusakan(data: d)),
                                );
                                await muatUlang();
                              },
                              isi: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${d['jumlah']} x ${(d['barang'] as Baris?)?['nama'] ?? '-'}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                      Lencana(label, warna),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(d['deskripsi'] as String,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 13)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${waktuIndo(bacaWaktu(d['dibuat_pada'])!)}'
                                    '${d['nama_pelapor'] != null ? '  •  ${d['nama_pelapor']}' : ''}',
                                    style: const TextStyle(
                                        fontSize: 11, color: Colors.grey),
                                  ),
                                  if (status == 'ditinjau') ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      '${bulat(d['jumlah_ditarik'])} unit ditarik dari stok',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.blue.shade700),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ======================= BUAT LAPORAN =======================
class FormLaporanKerusakan extends StatefulWidget {
  final int? barangId;
  const FormLaporanKerusakan({super.key, this.barangId});

  @override
  State<FormLaporanKerusakan> createState() => _FormLaporanKerusakanState();
}

class _FormLaporanKerusakanState extends State<FormLaporanKerusakan> {
  final _deskripsiC = TextEditingController();
  List<Baris> _barang = [];
  int? _barangId;
  int? _maks; // batas unit yang boleh dilaporkan (null = sedang dihitung)
  int _jumlah = 1;
  FotoDipilih? _foto;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _barangId = widget.barangId;
    _muatBarang();
    if (_barangId != null) _hitungMaks(_barangId!);
  }

  @override
  void dispose() {
    _deskripsiC.dispose();
    super.dispose();
  }

  Future<void> _muatBarang() async {
    try {
      final b = await LayananData.daftarBarang();
      if (mounted) setState(() => _barang = b);
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    }
  }

  /// Menghitung batas unit yang boleh dilaporkan untuk barang terpilih
  Future<void> _hitungMaks(int barangId) async {
    setState(() {
      _barangId = barangId;
      _maks = null;
    });
    try {
      final m = await LayananData.maksLaporRusak(barangId);
      if (!mounted || _barangId != barangId) return;
      setState(() {
        _maks = m;
        if (_jumlah > m) _jumlah = m < 1 ? 1 : m;
      });
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e), galat: true);
    }
  }

  Future<void> _pilihFoto() async {
    final f = await LayananBerkas.pilihFoto(context);
    if (f != null && mounted) setState(() => _foto = f);
  }

  Future<void> _kirim() async {
    if (_barangId == null) {
      tampilPesan(context, 'Pilih barang yang rusak.', galat: true);
      return;
    }
    final maks = _maks ?? 0;
    if (maks < 1) {
      tampilPesan(context, 'Tidak ada unit yang bisa dilaporkan untuk barang ini.',
          galat: true);
      return;
    }
    if (_jumlah > maks) {
      tampilPesan(context, 'Jumlah melebihi stok yang tersedia (maksimal $maks unit).',
          galat: true);
      return;
    }
    if (_deskripsiC.text.trim().isEmpty) {
      tampilPesan(context, 'Jelaskan kerusakannya.', galat: true);
      return;
    }
    if (_foto == null) {
      tampilPesan(context, 'Foto bukti wajib dilampirkan.', galat: true);
      return;
    }
    setState(() => _menyimpan = true);
    try {
      await LayananData.buatLaporanKerusakan(
        barangId: _barangId!,
        jumlah: _jumlah,
        deskripsi: _deskripsiC.text.trim(),
        foto: _foto!,
      );
      if (!mounted) return;
      tampilPesan(context, 'Laporan terkirim. Menunggu tinjauan admin.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _menyimpan = false);
        tampilPesan(context, pesanError(e), galat: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final maks = _maks;
    final habis = _barangId != null && maks != null && maks < 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Kerusakan Baru')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          const Kotak(
            warna: Color(0xFFE8F0FE),
            isi: Text(
              'Laporan ini akan ditinjau admin. Stok barang baru berkurang '
              'setelah admin menyetujui dan menarik barang untuk perbaikan.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(height: 16),
          const LabelIsian('Barang yang rusak'),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: warnaGaris),
            ),
            child: DropdownButton<int>(
              value: _barang.any((b) => b['id'] == _barangId) ? _barangId : null,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              hint: const Text('Pilih barang'),
              items: [
                for (final b in _barang)
                  DropdownMenuItem<int>(
                    value: b['id'] as int,
                    child: Text(b['nama'] as String),
                  ),
              ],
              onChanged: (v) {
                if (v != null) _hitungMaks(v);
              },
            ),
          ),
          if (_barangId != null) ...[
            const SizedBox(height: 8),
            if (maks == null)
              const Text('Menghitung stok yang tersedia...',
                  style: TextStyle(fontSize: 12, color: Colors.grey))
            else if (habis)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Tidak ada unit yang bisa dilaporkan. Semua unit sedang disewa, '
                  'dibersihkan, rusak, atau sudah dilaporkan.',
                  style: TextStyle(fontSize: 12, color: Colors.red.shade800),
                ),
              )
            else
              Text(
                'Maksimal dilaporkan: $maks unit (unit yang sedang disewa, '
                'dibersihkan, rusak, atau sudah dilaporkan tidak dihitung).',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(child: LabelIsian('Jumlah unit yang rusak')),
              Penghitung(
                nilai: _jumlah,
                minimal: 1,
                maksimal: (maks ?? 1) < 1 ? 1 : (maks ?? 1),
                saatBerubah: (v) => setState(() => _jumlah = v),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const LabelIsian('Keterangan kerusakan'),
          TextField(
            controller: _deskripsiC,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: dekorasiIsian('Contoh: kain tenda sobek 20 cm'),
          ),
          const SizedBox(height: 16),
          const LabelIsian('Foto bukti (wajib)'),
          InkWell(
            onTap: _pilihFoto,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 180,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: warnaGaris),
              ),
              child: _foto == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined, size: 36, color: Colors.grey),
                        SizedBox(height: 6),
                        Text('Ketuk untuk mengambil/memilih foto',
                            style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    )
                  : Image.memory(_foto!.bytes, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: (_menyimpan || maks == null || habis) ? null : _kirim,
            child: _menyimpan
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text('Kirim ke Admin'),
          ),
        ],
      ),
    );
  }
}

// ======================= DETAIL & TINJAUAN ADMIN =======================
class DetailKerusakan extends StatefulWidget {
  final Baris data;
  const DetailKerusakan({super.key, required this.data});

  @override
  State<DetailKerusakan> createState() => _DetailKerusakanState();
}

class _DetailKerusakanState extends State<DetailKerusakan> {
  late final TextEditingController _catatanC = TextEditingController(
      text: (widget.data['catatan_admin'] as String?) ?? '');
  bool _sibuk = false;

  @override
  void dispose() {
    _catatanC.dispose();
    super.dispose();
  }

  String? get _catatan =>
      _catatanC.text.trim().isEmpty ? null : _catatanC.text.trim();

  Future<void> _jalankan(Future<void> Function() aksi, String sukses) async {
    setState(() => _sibuk = true);
    try {
      await aksi();
      if (!mounted) return;
      tampilPesan(context, sukses);
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _sibuk = false);
        tampilPesan(context, pesanError(e), galat: true);
      }
    }
  }

  Future<void> _setujui() async {
    final d = widget.data;
    final nama = (d['barang'] as Baris?)?['nama'] ?? 'barang';
    final ya = await konfirmasi(
      context,
      judul: 'Tarik barang untuk perbaikan?',
      isi: 'Stok $nama akan LANGSUNG berkurang ${d['jumlah']} unit dan tidak '
          'bisa disewa sampai Anda mengembalikannya ke stok setelah diperbaiki.',
      ya: 'Ya, tarik barang',
    );
    if (!ya) return;
    await _jalankan(
      () => LayananData.tinjauKerusakan(d['id'] as int, true, _catatan),
      'Disetujui. Stok berkurang, barang dalam perbaikan.',
    );
  }

  Future<void> _tolak() async {
    final alasan = await mintaTeks(
      context,
      judul: 'Tolak laporan',
      petunjuk: 'Alasan penolakan',
      wajib: true,
      ya: 'Tolak',
    );
    if (alasan == null) return;
    await _jalankan(
      () => LayananData.tinjauKerusakan(widget.data['id'] as int, false, alasan),
      'Laporan ditolak. Stok tidak berubah.',
    );
  }

  Future<void> _selesai() async {
    final d = widget.data;
    final ya = await konfirmasi(
      context,
      judul: 'Barang sudah diperbaiki?',
      isi: '${bulat(d['jumlah_ditarik'])} unit akan dikembalikan ke stok dan '
          'bisa disewa lagi (stok bertambah).',
      ya: 'Ya, kembalikan ke stok',
    );
    if (!ya) return;
    await _jalankan(
      () => LayananData.selesaikanPerbaikan(d['id'] as int, _catatan),
      'Barang dikembalikan ke stok.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final admin = SesiStaf.akun?.admin ?? false;
    final status = d['status'] as String;
    final (label, warna) = _infoStatus(status);
    final foto = d['foto_bukti'] as String?;

    final penjelasan = switch (status) {
      'dilaporkan' => 'Menunggu tinjauan admin. Stok belum berkurang.',
      'ditinjau' =>
        'Barang ditarik untuk perbaikan: ${bulat(d['jumlah_ditarik'])} unit sudah dikurangi dari stok.',
      'selesai' => 'Sudah diperbaiki dan dikembalikan ke stok.',
      'ditolak' => 'Laporan ditolak admin. Stok tidak berubah.',
      _ => '',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Kerusakan')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
            children: [
              Kotak(
                isi: Column(
                  children: [
                    BarisInfo('Barang', '${(d['barang'] as Baris?)?['nama'] ?? '-'}'),
                    BarisInfo('Jumlah dilaporkan', '${d['jumlah']} unit'),
                    BarisInfo('Dilaporkan', waktuIndo(bacaWaktu(d['dibuat_pada'])!)),
                    if (d['nama_pelapor'] != null)
                      BarisInfo('Pelapor', '${d['nama_pelapor']}'),
                    if (d['diperbaiki_pada'] != null)
                      BarisInfo('Diperbaiki',
                          waktuIndo(bacaWaktu(d['diperbaiki_pada'])!)),
                    const Divider(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(d['deskripsi'] as String),
                    ),
                  ],
                ),
              ),
              const JudulBagian('Foto bukti'),
              if (foto == null)
                const Kotak(
                  isi: Text(
                    'Tidak ada foto. Laporan ini dicatat otomatis saat barang '
                    'dikembalikan penyewa dalam keadaan rusak.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                )
              else
                PemuatData<String>(
                  ambil: () => LayananData.alamatBuktiKerusakan(foto),
                  bangun: (context, url, ulang) => GestureDetector(
                    onTap: () => tampilFotoPenuh(context, url),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => const SizedBox(
                          height: 160,
                          child: Center(child: Text('Foto tidak bisa dimuat')),
                        ),
                      ),
                    ),
                  ),
                ),
              const JudulBagian('Status & tinjauan admin'),
              Kotak(
                isi: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Lencana(label, warna),
                    const SizedBox(height: 8),
                    Text(penjelasan, style: const TextStyle(fontSize: 13)),
                    if ((d['catatan_admin'] as String?)?.isNotEmpty == true &&
                        !(admin && (status == 'dilaporkan' || status == 'ditinjau'))) ...[
                      const SizedBox(height: 8),
                      Text('Catatan admin: ${d['catatan_admin']}',
                          style: const TextStyle(fontSize: 13)),
                    ],
                  ],
                ),
              ),

              // ---------- Tombol admin sesuai status ----------
              if (admin && (status == 'dilaporkan' || status == 'ditinjau')) ...[
                const SizedBox(height: 16),
                const LabelIsian('Catatan admin (opsional)'),
                TextField(
                  controller: _catatanC,
                  maxLines: 2,
                  decoration: dekorasiIsian('Contoh: dikirim ke tukang jahit'),
                ),
                const SizedBox(height: 16),
                if (status == 'dilaporkan') ...[
                  FilledButton(
                    onPressed: _sibuk ? null : _setujui,
                    child: const Text('Setujui & Tarik Barang (Stok Berkurang)'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _sibuk ? null : _tolak,
                    child: const Text('Tolak Laporan'),
                  ),
                ] else
                  FilledButton(
                    onPressed: _sibuk ? null : _selesai,
                    child: const Text('Sudah Diperbaiki: Kembalikan ke Stok'),
                  ),
              ],
            ],
          ),
          if (_sibuk)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x66FFFFFF),
                child: Center(child: CircularProgressIndicator(color: warnaHijau)),
              ),
            ),
        ],
      ),
    );
  }
}
