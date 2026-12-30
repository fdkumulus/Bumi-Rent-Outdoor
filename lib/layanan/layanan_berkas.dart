import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'klien_supabase.dart';

/// Foto yang dipilih dari kamera/galeri (belum diunggah)
class FotoDipilih {
  final Uint8List bytes;
  final String? mime;
  FotoDipilih(this.bytes, this.mime);
}

class LayananBerkas {
  /// Menampilkan pilihan Kamera / Galeri lalu mengembalikan fotonya.
  static Future<FotoDipilih?> pilihFoto(BuildContext context) async {
    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil dengan kamera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (sumber == null) return null;

    final x = await ImagePicker().pickImage(
      source: sumber,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (x == null) return null;
    return FotoDipilih(await x.readAsBytes(), x.mimeType);
  }

  /// Mengunggah foto ke bucket Supabase Storage. Mengembalikan path file.
  static Future<String> unggah(
      String bucket, String path, FotoDipilih foto) async {
    await supabase.storage.from(bucket).uploadBinary(
          path,
          foto.bytes,
          fileOptions: FileOptions(
            contentType: foto.mime ?? 'image/jpeg',
            upsert: true,
          ),
        );
    return path;
  }

  /// Alamat sementara (1 jam) untuk melihat foto di bucket privat
  static Future<String> alamatPrivat(String bucket, String path) {
    return supabase.storage.from(bucket).createSignedUrl(path, 3600);
  }

  /// Alamat foto di bucket publik (foto-barang)
  static String alamatPublik(String bucket, String path) {
    return supabase.storage.from(bucket).getPublicUrl(path);
  }

  /// Awalan folder untuk file milik akun yang login (aturan keamanan storage)
  static String get awalanSaya => supabase.auth.currentUser!.id;
}
