import 'klien_supabase.dart';
import 'layanan_berkas.dart';

typedef Baris = Map<String, dynamic>;

/// Semua pengambilan & penyimpanan data ke Supabase ada di sini.
/// Perubahan penting memakai fungsi (RPC) buatan database kita (file 02),
/// sehingga aturan bisnis (stok, status, DP, dll) dijaga oleh database.
class LayananData {
  // ======================================================================
  // BERANDA
  // ======================================================================
  static Future<Map<String, int>> ringkasanBeranda() async {
    final sewa = await supabase
        .from('sewa')
        .select('status, batas_kembali, batas_bayar_dp')
        .inFilter('status', ['menunggu_dp', 'siap_ambil', 'sedang_disewa']);
    final ktp = await supabase.from('v_antrean_verifikasi').select('pengguna_id');
    final refund =
        await supabase.from('v_antrean_pengembalian_dana').select('refund_id');
    final perpanjangan =
        await supabase.from('perpanjangan_sewa').select('id').eq('status', 'diajukan');

    final sekarang = DateTime.now();
    int hitung(String s) => sewa.where((r) => r['status'] == s).length;

    final menungguDp = sewa
        .where((r) =>
            r['status'] == 'menunggu_dp' &&
            DateTime.parse(r['batas_bayar_dp'] as String).isAfter(sekarang))
        .length;
    final terlambat = sewa
        .where((r) =>
            r['status'] == 'sedang_disewa' &&
            DateTime.parse(r['batas_kembali'] as String).isBefore(sekarang))
        .length;

    return {
      'menunggu_dp': menungguDp,
      'siap_ambil': hitung('siap_ambil'),
      'sedang_disewa': hitung('sedang_disewa'),
      'terlambat': terlambat,
      'ktp': ktp.length,
      'refund': refund.length,
      'perpanjangan': perpanjangan.length,
    };
  }

  // ======================================================================
  // TRANSAKSI SEWA
  // ======================================================================

  /// Daftar sewa menurut status, lengkap dengan nama penyewa
  static Future<List<Baris>> daftarSewa(String status) async {
    final aktif = ['menunggu_dp', 'siap_ambil', 'sedang_disewa'].contains(status);
    final baris = await supabase
        .from('sewa')
        .select('id, kode_booking, status, tanggal_mulai, tanggal_selesai, '
            'total_biaya, jumlah_dp, batas_kembali, batas_bayar_dp, '
            'waktu_ambil_mulai, pengguna_id')
        .eq('status', status)
        .order(aktif ? 'tanggal_mulai' : 'dibuat_pada', ascending: aktif)
        .limit(100);
    return _tambahNama(baris);
  }

  static Future<List<Baris>> _tambahNama(List<Baris> baris) async {
    final ids = baris.map((b) => b['pengguna_id']).toSet().toList();
    final nama = <dynamic, String>{};
    if (ids.isNotEmpty) {
      final p = await supabase
          .from('pengguna')
          .select('id, nama_lengkap')
          .inFilter('id', ids);
      for (final r in p) {
        nama[r['id']] = r['nama_lengkap'] as String;
      }
    }
    return baris
        .map((b) => {...b, 'nama_penyewa': nama[b['pengguna_id']] ?? '-'})
        .toList();
  }

  /// Mencari sewa dari kode booking. Mengembalikan id sewa.
  static Future<int> cariKodeBooking(String kode) async {
    final hasil = await supabase.rpc('cari_booking', params: {'p_kode': kode});
    final m = hasil as Map<String, dynamic>;
    return (m['sewa'] as Map<String, dynamic>)['id'] as int;
  }

  /// Semua rincian satu penyewaan
  static Future<Baris> detailSewa(int id) async {
    final sewa = await supabase
        .from('sewa')
        .select('*, '
            'sewa_item(id, jumlah, harga_per_malam, subtotal, jumlah_kembali_baik, '
            'jumlah_rusak, jumlah_hilang, barang(nama)), '
            'pembayaran(id, jenis, metode, jumlah, status, dibayar_pada), '
            'perpanjangan_sewa(id, tambah_malam, biaya_tambahan, status, sudah_dibayar, dibuat_pada), '
            'denda(id, jenis, jumlah, status, keterangan)')
        .eq('id', id)
        .single();
    final pengguna = await supabase
        .from('pengguna')
        .select('id, nama_lengkap, email')
        .eq('id', sewa['pengguna_id'])
        .single();
    final profil = await supabase
        .from('profil_penyewa')
        .select('no_hp, alamat, usia, foto_ktp, status_verifikasi, diblacklist, alasan_blacklist')
        .eq('pengguna_id', sewa['pengguna_id'])
        .maybeSingle();
    return {'sewa': sewa, 'pengguna': pengguna, 'profil': profil};
  }

  static Future<void> konfirmasiDp(int sewaId) =>
      supabase.rpc('konfirmasi_dp', params: {'p_sewa_id': sewaId});

  static Future<void> batalkanSewa(int sewaId, String alasan) => supabase
      .rpc('batalkan_sewa', params: {'p_sewa_id': sewaId, 'p_alasan': alasan});

  static Future<void> prosesAmbil(int sewaId, {bool abaikanJadwal = false}) =>
      supabase.rpc('proses_ambil',
          params: {'p_sewa_id': sewaId, 'p_abaikan_jadwal': abaikanJadwal});

  static Future<void> putuskanPerpanjangan(int id, bool setuju, String? catatan) =>
      supabase.rpc('putuskan_perpanjangan',
          params: {'p_id': id, 'p_setuju': setuju, 'p_catatan': catatan});

  static Future<void> prosesPengembalian({
    required int sewaId,
    required List<Baris> item,
    required double denda,
    required String jenisDenda,
    String? keteranganDenda,
    required bool dendaDibayar,
    String? catatan,
  }) {
    return supabase.rpc('proses_pengembalian', params: {
      'p_sewa_id': sewaId,
      'p_item': item,
      'p_denda': denda,
      'p_jenis_denda': jenisDenda,
      'p_keterangan_denda': keteranganDenda,
      'p_denda_dibayar': dendaDibayar,
      'p_catatan': catatan,
    });
  }

  static Future<void> aturBlacklist(
          int penggunaId, bool status, String alasan, int? sewaId) =>
      supabase.rpc('atur_blacklist', params: {
        'p_pengguna_id': penggunaId,
        'p_status': status,
        'p_alasan': alasan,
        'p_sewa_id': sewaId,
      });

  static Future<String> alamatKtp(String path) =>
      LayananBerkas.alamatPrivat('ktp', path);

  // ======================================================================
  // ANTREAN (verifikasi KTP, refund, perpanjangan)
  // ======================================================================
  static Future<List<Baris>> antreanKtp() =>
      supabase.from('v_antrean_verifikasi').select();

  static Future<List<Baris>> antreanRefund() =>
      supabase.from('v_antrean_pengembalian_dana').select();

  static Future<List<Baris>> antreanPerpanjangan() async {
    final baris = await supabase
        .from('perpanjangan_sewa')
        .select('id, sewa_id, tambah_malam, biaya_tambahan, dibuat_pada')
        .eq('status', 'diajukan')
        .order('dibuat_pada');
    final ids = baris.map((b) => b['sewa_id']).toSet().toList();
    final kode = <dynamic, String?>{};
    if (ids.isNotEmpty) {
      final s = await supabase
          .from('sewa')
          .select('id, kode_booking')
          .inFilter('id', ids);
      for (final r in s) {
        kode[r['id']] = r['kode_booking'] as String?;
      }
    }
    return baris.map((b) => {...b, 'kode_booking': kode[b['sewa_id']]}).toList();
  }

  static Future<void> verifikasiPenyewa(
          int penggunaId, bool setuju, String? catatan) =>
      supabase.rpc('verifikasi_penyewa', params: {
        'p_pengguna_id': penggunaId,
        'p_setuju': setuju,
        'p_catatan': catatan,
      });

  static Future<void> selesaikanRefund(
      int id, FotoDipilih? bukti, String? catatan) async {
    String? path;
    if (bukti != null) {
      path = await LayananBerkas.unggah(
        'bukti-refund',
        '${LayananBerkas.awalanSaya}/refund_${id}_${DateTime.now().millisecondsSinceEpoch}',
        bukti,
      );
    }
    await supabase.rpc('selesaikan_pengembalian_dana',
        params: {'p_id': id, 'p_bukti': path, 'p_catatan': catatan});
  }

  // ======================================================================
  // STOK BARANG
  // ======================================================================
  static Future<List<Baris>> daftarBarang() => supabase
      .from('barang')
      .select('id, nama, deskripsi, harga_per_malam, stok_total, stok_dibersihkan, '
          'stok_rusak, aktif, kategori_id, kategori(nama), '
          'foto_barang(id, path, utama, urutan)')
      .order('nama');

  static Future<List<Baris>> daftarKategori() =>
      supabase.from('kategori').select('id, nama').order('nama');

  static Future<int> tambahKategori(String nama) async {
    final r = await supabase
        .from('kategori')
        .insert({'nama': nama})
        .select('id')
        .single();
    return r['id'] as int;
  }

  /// Menambah barang baru (id == null) atau mengubah barang yang ada.
  /// Harga hanya ikut dikirim jika [kirimHarga] true (admin / barang baru).
  static Future<int> simpanBarang({
    int? id,
    required String nama,
    String? deskripsi,
    required int kategoriId,
    required double harga,
    required int stokTotal,
    required bool aktif,
    required bool kirimHarga,
  }) async {
    if (kirimHarga && harga <= 0) {
      throw const FormatException('Harga per malam harus lebih dari 0.');
    }
    if (stokTotal < 0) {
      throw const FormatException('Stok tidak boleh minus.');
    }
    final data = <String, dynamic>{
      'nama': nama,
      'deskripsi': deskripsi,
      'kategori_id': kategoriId,
      'stok_total': stokTotal,
      'aktif': aktif,
    };
    if (kirimHarga) data['harga_per_malam'] = harga;

    if (id == null) {
      final r = await supabase.from('barang').insert(data).select('id').single();
      return r['id'] as int;
    }
    await supabase.from('barang').update(data).eq('id', id);
    return id;
  }

  static Future<void> hapusBarang(int id) =>
      supabase.from('barang').delete().eq('id', id);

  static Future<void> tandaiSiapDisewa(int barangId, int jumlah) => supabase.rpc(
      'tandai_siap_disewa',
      params: {'p_barang_id': barangId, 'p_jumlah': jumlah});

  static String alamatFotoBarang(String path) =>
      LayananBerkas.alamatPublik('foto-barang', path);

  static Future<void> tambahFotoBarang(
      int barangId, FotoDipilih foto, bool utama) async {
    final path = await LayananBerkas.unggah(
      'foto-barang',
      '$barangId/${DateTime.now().millisecondsSinceEpoch}',
      foto,
    );
    await supabase
        .from('foto_barang')
        .insert({'barang_id': barangId, 'path': path, 'utama': utama});
  }

  static Future<void> hapusFotoBarang(int fotoId, String path) async {
    await supabase.from('foto_barang').delete().eq('id', fotoId);
    await supabase.storage.from('foto-barang').remove([path]);
  }

  static Future<void> jadikanFotoUtama(int barangId, int fotoId) async {
    await supabase.from('foto_barang').update({'utama': false}).eq('barang_id', barangId);
    await supabase.from('foto_barang').update({'utama': true}).eq('id', fotoId);
  }

  // ======================================================================
  // LAPORAN KERUSAKAN
  // ======================================================================
  static Future<List<Baris>> daftarKerusakan() async {
    final baris = await supabase
        .from('laporan_kerusakan')
        .select('id, jumlah, deskripsi, foto_bukti, status, catatan_admin, '
            'jumlah_ditarik, diperbaiki_pada, '
            'dibuat_pada, dilaporkan_oleh, barang(nama)')
        .order('dibuat_pada', ascending: false)
        .limit(100);
    final ids = baris.map((b) => b['dilaporkan_oleh']).whereType<int>().toSet().toList();
    final nama = <dynamic, String>{};
    if (ids.isNotEmpty) {
      final p = await supabase
          .from('pengguna')
          .select('id, nama_lengkap')
          .inFilter('id', ids);
      for (final r in p) {
        nama[r['id']] = r['nama_lengkap'] as String;
      }
    }
    return baris
        .map((b) => {...b, 'nama_pelapor': nama[b['dilaporkan_oleh']]})
        .toList();
  }

  static Future<void> buatLaporanKerusakan({
    required int barangId,
    required int jumlah,
    required String deskripsi,
    required FotoDipilih foto,
  }) async {
    final path = await LayananBerkas.unggah(
      'bukti-kerusakan',
      '${LayananBerkas.awalanSaya}/rusak_${DateTime.now().millisecondsSinceEpoch}',
      foto,
    );
    await supabase.from('laporan_kerusakan').insert({
      'barang_id': barangId,
      'jumlah': jumlah,
      'deskripsi': deskripsi,
      'foto_bukti': path,
    });
  }

  /// Batas unit yang boleh dilaporkan rusak (dihitung database)
  static Future<int> maksLaporRusak(int barangId) async {
    final hasil =
        await supabase.rpc('maks_lapor_rusak', params: {'p_barang_id': barangId});
    return (hasil as num).toInt();
  }

  /// Admin: setujui (stok langsung berkurang) atau tolak laporan
  static Future<void> tinjauKerusakan(int id, bool setuju, String? catatan) =>
      supabase.rpc('tinjau_laporan_kerusakan',
          params: {'p_id': id, 'p_setuju': setuju, 'p_catatan': catatan});

  /// Admin: barang sudah diperbaiki, kembalikan ke stok (stok bertambah)
  static Future<void> selesaikanPerbaikan(int id, String? catatan) =>
      supabase.rpc('selesaikan_perbaikan',
          params: {'p_id': id, 'p_catatan': catatan});

  static Future<String> alamatBuktiKerusakan(String path) =>
      LayananBerkas.alamatPrivat('bukti-kerusakan', path);

  // ======================================================================
  // SEDANG DISEWA (admin & staff)
  // ======================================================================
  static Future<List<Baris>> sedangDisewa() async {
    final baris = await supabase.from('v_sedang_disewa').select();
    // Satu penyewaan bisa punya beberapa barang -> kelompokkan per sewa_id
    final peta = <int, Baris>{};
    for (final b in baris) {
      final id = b['sewa_id'] as int;
      final entri = peta.putIfAbsent(id, () => {...b, 'daftar_barang': <String>[]});
      (entri['daftar_barang'] as List<String>).add('${b['jumlah']} x ${b['barang']}');
    }
    final hasil = peta.values.toList();
    hasil.sort((a, b) {
      final ta = (a['terlambat'] == true) ? 0 : 1;
      final tb = (b['terlambat'] == true) ? 0 : 1;
      if (ta != tb) return ta.compareTo(tb);
      return (a['batas_kembali'] as String).compareTo(b['batas_kembali'] as String);
    });
    return hasil;
  }

  // ======================================================================
  // KHUSUS ADMIN
  // ======================================================================
  static Future<List<Baris>> laporanPendapatan(String periode) async {
    final hasil =
        await supabase.rpc('laporan_pendapatan', params: {'p_periode': periode});
    return (hasil as List).cast<Baris>();
  }

  static Future<List<Baris>> aktivitasStaf() => supabase
      .from('v_aktivitas_staff')
      .select()
      .order('waktu', ascending: false)
      .limit(150);

  static Future<List<Baris>> daftarStaf() => supabase
      .from('pengguna')
      .select('id, nama_lengkap, email, peran, aktif, dibuat_pada')
      .inFilter('peran', ['staff', 'admin'])
      .order('peran')
      .order('nama_lengkap');

  static Future<void> ubahAktifStaf(int id, bool aktif) =>
      supabase.from('pengguna').update({'aktif': aktif}).eq('id', id);
}
