import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../logic/photo_prepare.dart';
import '../models/photo.dart';

class PhotoRepository {
  PhotoRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  static const bucket = 'album-photos';

  Future<List<Photo>> list(String albumId) async {
    final rows = await _client
        .from('photos')
        .select('id, album_id, storage_path, uploaded_by, created_at')
        .eq('album_id', albumId)
        .order('created_at', ascending: true);
    return [for (final row in rows) Photo.fromJson(row)];
  }

  Future<List<Photo>> withSignedUrls(List<Photo> photos) async {
    if (photos.isEmpty) return photos;
    final results = await _client.storage.from(bucket).createSignedUrlsResult([
      for (final photo in photos) photo.storagePath,
    ], 60 * 60);
    final byPath = <String, String>{};
    for (final result in results) {
      if (result is SignedUrlSuccess) {
        byPath[result.path] = result.signedUrl;
      }
    }
    return [
      for (final photo in photos)
        if (byPath[photo.storagePath] != null)
          photo.copyWith(signedUrl: byPath[photo.storagePath])
        else
          photo,
    ];
  }

  Future<Photo> upload({
    required String albumId,
    required String userId,
    required Uint8List bytes,
  }) async {
    final prepared = preparePhotoBytes(bytes);
    final id = const Uuid().v4();
    final path = '$albumId/$id.jpg';
    await _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          prepared,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    try {
      final row = await _client
          .from('photos')
          .insert({
            'id': id,
            'album_id': albumId,
            'storage_path': path,
            'uploaded_by': userId,
          })
          .select('id, album_id, storage_path, uploaded_by, created_at')
          .single();
      return Photo.fromJson(row);
    } catch (error) {
      try {
        await _client.storage.from(bucket).remove([path]);
      } catch (_) {}
      rethrow;
    }
  }

  Future<Uint8List> download(String storagePath) {
    return _client.storage.from(bucket).download(storagePath);
  }

  Future<void> delete(Photo photo) async {
    // Remove the file first. The storage policy checks the photo row, so the
    // row has to still be there for the person who uploaded it.
    try {
      await _client.storage.from(bucket).remove([photo.storagePath]);
    } catch (_) {}
    await _client.from('photos').delete().eq('id', photo.id);
  }
}
