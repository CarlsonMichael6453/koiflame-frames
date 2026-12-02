import 'dart:convert';
import 'dart:typed_data';

import 'package:sembast/sembast.dart';

import '../models/photo.dart';

/// On-device copies of album photos so a frame keeps playing offline.
///
/// Phones and tablets store the database as a file. The web build, including
/// Chromium on a Raspberry Pi, stores it in IndexedDB.
class PhotoCache {
  PhotoCache(this._db);

  final Database _db;
  final _photos = stringMapStoreFactory.store('photos');
  final _manifests = stringMapStoreFactory.store('manifests');

  Future<void> putBytes(String photoId, Uint8List bytes) {
    return _photos.record(photoId).put(_db, {'b': base64Encode(bytes)});
  }

  Future<Uint8List?> getBytes(String photoId) async {
    final row = await _photos.record(photoId).get(_db);
    final raw = row?['b'];
    if (raw is! String || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> remove(String photoId) {
    return _photos.record(photoId).delete(_db);
  }

  Future<void> saveManifest(String albumId, List<Photo> photos) {
    return _manifests.record(albumId).put(_db, {
      'photos': [for (final photo in photos) photo.toJson()],
    });
  }

  Future<List<Photo>> loadManifest(String albumId) async {
    final row = await _manifests.record(albumId).get(_db);
    final list = row?['photos'];
    if (list is! List) return const [];
    final photos = <Photo>[];
    for (final item in list) {
      if (item is! Map) continue;
      final photo = Photo.tryParse(Map<String, dynamic>.from(item));
      if (photo != null) photos.add(photo);
    }
    return photos;
  }
}
