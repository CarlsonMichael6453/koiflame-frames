import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/album.dart';

class AlbumRepository {
  AlbumRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<Album>> listMine() async {
    final rows = await _client
        .from('albums')
        .select('id, name, owner_id, pin, created_at')
        .order('created_at', ascending: false);
    final albums = [for (final row in rows) Album.fromJson(row)];
    if (albums.isEmpty) return albums;

    final photoRows = await _client
        .from('photos')
        .select('album_id')
        .inFilter('album_id', albums.map((album) => album.id).toList());
    final counts = <String, int>{};
    for (final row in photoRows) {
      final albumId = row['album_id'] as String;
      counts[albumId] = (counts[albumId] ?? 0) + 1;
    }
    return [
      for (final album in albums)
        album.copyWith(photoCount: counts[album.id] ?? 0),
    ];
  }

  Future<Album> create(String name) async {
    final row = await _client.rpc('create_album', params: {'p_name': name});
    return _albumFromRpc(row);
  }

  Future<Album> join(String pin) async {
    final row = await _client.rpc('join_album', params: {'p_pin': pin});
    return _albumFromRpc(row);
  }

  Future<void> leave({required String albumId, required String userId}) {
    return _client
        .from('album_members')
        .delete()
        .eq('album_id', albumId)
        .eq('user_id', userId);
  }

  Future<void> deleteAlbum(String albumId) async {
    final rows = await _client
        .from('photos')
        .select('storage_path')
        .eq('album_id', albumId);
    final paths = [for (final row in rows) row['storage_path'] as String];
    const batch = 100;
    for (var start = 0; start < paths.length; start += batch) {
      final end = start + batch > paths.length ? paths.length : start + batch;
      await _client.storage
          .from('album-photos')
          .remove(paths.sublist(start, end));
    }
    await _client.from('albums').delete().eq('id', albumId);
  }

  Album _albumFromRpc(dynamic row) {
    final payload = row is List && row.isNotEmpty ? row.first : row;
    return Album.fromJson(Map<String, dynamic>.from(payload as Map));
  }

  Future<void> saveFrame({
    required String frameId,
    required String userId,
    required String albumId,
    required String name,
    required int secondsPerSlide,
    required bool shuffle,
  }) {
    return _client.from('frames').upsert({
      'id': frameId,
      'user_id': userId,
      'album_id': albumId,
      'name': name,
      'seconds_per_slide': secondsPerSlide,
      'shuffle': shuffle,
    });
  }
}
