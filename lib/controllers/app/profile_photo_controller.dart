// Foto profil: disimpan hanya di perangkat, di folder yang dikecualikan dari
// cadangan. Tidak pernah dikirim ke server.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Pemilih foto. Dipisah supaya tes tidak butuh galeri.
abstract class PhotoPicker {
  /// Lokasi salinan sementara foto terpilih, atau null kalau dibatalkan.
  Future<String?> pick();
}

class _GalleryPicker implements PhotoPicker {
  @override
  Future<String?> pick() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    return file?.path;
  }
}

final photoPickerProvider = Provider<PhotoPicker>((ref) => _GalleryPicker());

final photoFolderProvider = Provider<Future<Directory> Function()>(
  (ref) => getApplicationSupportDirectory,
);

class ProfilePhotoController extends AsyncNotifier<File?> {
  Future<Directory> _folder() async =>
      Directory('${(await ref.read(photoFolderProvider)()).path}/profile');

  @override
  Future<File?> build() async {
    try {
      final folder = await _folder();
      if (!await folder.exists()) return null;
      await for (final entry in folder.list()) {
        if (entry is File) return entry;
      }
    } on Exception {
      // Tanpa folder, avatar memakai inisial.
    }
    return null;
  }

  Future<void> change() async {
    final picked = await ref.read(photoPickerProvider).pick();
    if (picked == null) return;
    final folder = await _folder();
    await folder.create(recursive: true);
    // Nama baru tiap kali, supaya gambar lama tidak tertahan di cache.
    final target = await File(picked)
        .copy('${folder.path}/${DateTime.now().microsecondsSinceEpoch}.jpg');
    await _deleteAllExcept(folder, target.path);
    await File(picked).delete();
    state = AsyncData(target);
  }

  Future<void> remove() async {
    final folder = await _folder();
    if (await folder.exists()) await _deleteAllExcept(folder, null);
    state = const AsyncData(null);
  }

  Future<void> _deleteAllExcept(Directory folder, String? keep) async {
    await for (final entry in folder.list()) {
      if (entry is File &&
          entry.uri.pathSegments.last != keep?.split('/').last) {
        await entry.delete();
      }
    }
  }
}

final profilePhotoProvider =
    AsyncNotifierProvider<ProfilePhotoController, File?>(
      ProfilePhotoController.new,
    );
