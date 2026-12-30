import '../model/model.dart';
import '../model/sesi_penyewa.dart';
import 'klien_supabase.dart';
import 'layanan_berkas.dart';
import 'layanan_data.dart';

/// Besar DP yang ditampilkan sebagai perkiraan. Angka sebenarnya
/// dihitung database saat sewa dibuat (tabel pengaturan).
const persenDpTampil = 20;

String _tgl(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Semua pengambilan & penyimpanan data untuk halaman penyewa.
/// Keamanan dijaga database (RLS): penyewa hanya menerima datanya sendiri.
class LayananPenyewa {
  static int get _akunId => SesiStaf.akun!.id;

  // ======================================================================
  // PROFIL & KTP
  // ======================================================================
  static Future<Baris> profil() => supabase
      .from('profil_penyewa')
      .select('no_hp, alamat, usia, foto_ktp, status_verifikasi, '
          'catatan_verifikasi, diblacklist')
      .eq('pengguna_id', _akunId)
      .single();

  static Future<void> simpanBiodata({
    required String noHp,
    required String alamat,
    required int usia,
  }) =>
      supabase.from('profil_penyewa').update({
        'no_hp': noHp,
        'alamat': alamat,
        'usia': usia,
      }).eq('pengguna_id', _akunId);

  /// Mengunggah foto KTP baru. Nama file selalu baru supaya status
  /// verifikasi otomatis kembali menjadi "menunggu" pemeriksaan staff.
  static Future<void> unggahKtp(FotoDipilih foto) async {
    final path = await LayananBerkas.unggah(
      'ktp',
      '${LayananBerkas.awalanSaya}/ktp_${DateTime.now().millisecondsSinceEpoch}',
      foto,
    );
    await supabase
        .from('profil_penyewa')
        .update({'foto_ktp': path}).eq('pengguna_id', _akunId);
  }

  static Future<String> alamatKtp(String path) =>
      LayananBerkas.alamatPrivat('ktp', path);

  // ======================================================================
  // NOTIFIKASI
  // ======================================================================
  static Future<List<Baris>> notifikasi() => supabase
      .from('notifikasi')
      .select('id, judul, isi, dibaca, dibuat_pada')
      .order('dibuat_pada', ascending: false)
      .limit(60);

  static Future<void> tandaiDibaca(int id) =>
      supabase.from('notifikasi').update({'dibaca': true}).eq('id', id);

  static Future<void> tandaiSemuaDibaca() =>
      supabase.from('notifikasi').update({'dibaca': true}).eq('dibaca', false);

  static Future<int> segarkanNotifikasi() async {
    final r = await supabase.from('notifikasi').select('id').eq('dibaca', false);
    SesiPenyewa.belumDibaca.value = r.length;
    return r.length;
  }

  // ======================================================================
  // INFO TOKO & ATURAN
  // ======================================================================
  static Future<Baris?> infoToko() =>
      supabase.from('info_toko').select().maybeSingle();

  static Future<List<Baris>> aturanSewa() =>
      supabase.from('aturan_sewa').select('urutan, judul, isi').order('urutan');

  static String alamatInfoToko(String path) =>
      LayananBerkas.alamatPublik('info-toko', path);

  // ======================================================================
  // KATALOG
  // ======================================================================
  static Future<List<Baris>> katalog() =>
      supabase.from('v_katalog').select().order('nama');

  /// Stok tersedia semua barang pada rentang tanggal (barang_id -> stok)
  static Future<Map<int, int>> stokTanggal(DateTime mulai, DateTime selesai) async {
    final hasil = await supabase.rpc('cek_stok',
        params: {'p_mulai': _tgl(mulai), 'p_selesai': _tgl(selesai)});
    final peta = <int, int>{};
    for (final x in (hasil as List).cast<Baris>()) {
      peta[x['barang_id'] as int] = x['stok_tersedia'] as int;
    }
    return peta;
  }

  static Future<List<Baris>> fotoBarang(int barangId) => supabase
      .from('foto_barang')
      .select('path, utama, urutan')
      .eq('barang_id', barangId)
      .order('utama', ascending: false)
      .order('urutan');

  static Future<List<Baris>> ulasanBarang(int barangId) => supabase
      .from('v_ulasan_publik')
      .select()
      .eq('barang_id', barangId)
      .order('dibuat_pada', ascending: false)
      .limit(20);

  static String alamatFoto(String path) =>
      LayananBerkas.alamatPublik('foto-barang', path);

  // ======================================================================
  // KERANJANG
  // ======================================================================
  static Future<int> _idKeranjang() async {
    final k = await supabase
        .from('keranjang')
        .select('id')
        .eq('pengguna_id', _akunId)
        .maybeSingle();
    if (k != null) return k['id'] as int;
    final baru = await supabase
        .from('keranjang')
        .insert({'pengguna_id': _akunId})
        .select('id')
        .single();
    return baru['id'] as int;
  }

  /// Keranjang lengkap: tanggal + daftar barang
  static Future<Baris> keranjang() async {
    final id = await _idKeranjang();
    final k = await supabase
        .from('keranjang')
        .select('id, tanggal_mulai, tanggal_selesai')
        .eq('id', id)
        .single();
    final item = await supabase
        .from('keranjang_item')
        .select('id, jumlah, barang_id, barang(nama, harga_per_malam)')
        .eq('keranjang_id', id)
        .order('id');
    final ada = item.where((r) => r['barang'] != null).toList();
    SesiPenyewa.jumlahKeranjang.value =
        ada.fold<int>(0, (s, r) => s + (r['jumlah'] as int));
    return {...k, 'item': ada};
  }

  static Future<void> segarkanBadgeKeranjang() async {
    await keranjang();
  }

  static Future<void> setTanggal(int keranjangId, DateTime? mulai, DateTime? selesai) =>
      supabase.from('keranjang').update({
        'tanggal_mulai': mulai == null ? null : _tgl(mulai),
        'tanggal_selesai': selesai == null ? null : _tgl(selesai),
      }).eq('id', keranjangId);

  static Future<int> jumlahDiKeranjang(int barangId) async {
    final id = await _idKeranjang();
    final r = await supabase
        .from('keranjang_item')
        .select('jumlah')
        .eq('keranjang_id', id)
        .eq('barang_id', barangId)
        .maybeSingle();
    return r == null ? 0 : r['jumlah'] as int;
  }

  /// Mengatur jumlah barang di keranjang (0 = hapus)
  static Future<void> setJumlahKeranjang(int barangId, int jumlah) async {
    final id = await _idKeranjang();
    if (jumlah <= 0) {
      await supabase
          .from('keranjang_item')
          .delete()
          .eq('keranjang_id', id)
          .eq('barang_id', barangId);
    } else {
      await supabase.from('keranjang_item').upsert({
        'keranjang_id': id,
        'barang_id': barangId,
        'jumlah': jumlah,
      }, onConflict: 'keranjang_id,barang_id');
    }
  }

  // ======================================================================
  // PENYEWAAN
  // ======================================================================
  static Future<int> buatSewa(DateTime mulai, DateTime selesai) async {
    final id = await supabase.rpc('buat_sewa',
        params: {'p_mulai': _tgl(mulai), 'p_selesai': _tgl(selesai)});
    return id as int;
  }

  static Future<List<Baris>> riwayat() => supabase
      .from('sewa')
      .select('id, kode_booking, status, tanggal_mulai, tanggal_selesai, '
          'jumlah_malam, total_biaya, jumlah_dp, batas_bayar_dp, '
          'waktu_ambil_mulai, batas_kembali, dibuat_pada, '
          'sewa_item(jumlah, barang_id, harga_per_malam, barang(nama)), ulasan(id)')
      .order('dibuat_pada', ascending: false);

  static Future<Baris> detailSewa(int id) => supabase
      .from('sewa')
      .select('*, '
          'sewa_item(id, jumlah, barang_id, harga_per_malam, subtotal, barang(nama)), '
          'pembayaran(jenis, metode, jumlah, status, dibayar_pada), '
          'perpanjangan_sewa(id, tambah_malam, biaya_tambahan, status, catatan, sudah_dibayar), '
          'denda(jenis, jumlah, status, keterangan), '
          'pengembalian_dana(jumlah, status), ulasan(id)')
      .eq('id', id)
      .single();

  static Future<void> batalkan(int sewaId, String? alasan) => supabase
      .rpc('batalkan_sewa', params: {'p_sewa_id': sewaId, 'p_alasan': alasan});

  static Future<void> ajukanPerpanjangan(int sewaId, int malam) =>
      supabase.rpc('ajukan_perpanjangan',
          params: {'p_sewa_id': sewaId, 'p_tambah_malam': malam});

  static Future<void> kirimUlasan(int sewaId, List<Baris> daftar) =>
      supabase.from('ulasan').insert(
          daftar.map((u) => {'sewa_id': sewaId, ...u}).toList());
}
