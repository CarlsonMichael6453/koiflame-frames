import 'dart:math';

import '../models/photo.dart';

/// Order of photos in a frame. New uploads are inserted so they play next,
/// without reshuffling the photos already on screen.
class SlideshowPlaylist {
  SlideshowPlaylist({this.shuffle = true, Random? random})
    : _random = random ?? Random();

  final bool shuffle;
  final Random _random;
  final List<Photo> photos = [];
  int index = 0;

  Photo? get current => photos.isEmpty ? null : photos[index];

  Photo? get upcoming {
    if (photos.length < 2) return null;
    return photos[(index + 1) % photos.length];
  }

  /// Replaces the playlist with [incoming].
  ///
  /// The first fill is shuffled when [shuffle] is on. Later calls keep the
  /// current order, drop photos that disappeared, and place brand new photos
  /// immediately after the one on screen.
  ///
  /// Returns the ids that were not in the playlist before.
  List<String> merge(List<Photo> incoming) {
    final incomingById = {for (final photo in incoming) photo.id: photo};
    if (photos.isEmpty) {
      photos.addAll(incoming);
      if (shuffle && photos.length > 1) {
        photos.shuffle(_random);
      }
      index = 0;
      return incoming.map((photo) => photo.id).toList();
    }

    final existingIds = photos.map((photo) => photo.id).toSet();
    final removed = existingIds.difference(incomingById.keys.toSet());
    final added = incoming
        .where((photo) => !existingIds.contains(photo.id))
        .toList();
    final currentId = current?.id;

    photos.removeWhere((photo) => removed.contains(photo.id));
    for (var i = 0; i < photos.length; i++) {
      final updated = incomingById[photos[i].id];
      if (updated != null) photos[i] = updated;
    }

    if (added.isNotEmpty) {
      var insertAt = photos.isEmpty ? 0 : (index + 1).clamp(0, photos.length);
      for (final photo in added) {
        photos.insert(insertAt, photo);
        insertAt += 1;
      }
    }

    _restoreIndex(currentId);
    return added.map((photo) => photo.id).toList();
  }

  void advance() {
    if (photos.length <= 1) return;
    index = (index + 1) % photos.length;
  }

  void remove(String id) {
    final currentId = current?.id;
    photos.removeWhere((photo) => photo.id == id);
    _restoreIndex(currentId == id ? null : currentId);
  }

  void _restoreIndex(String? currentId) {
    if (photos.isEmpty) {
      index = 0;
      return;
    }
    if (currentId == null) {
      index = index.clamp(0, photos.length - 1);
      return;
    }
    final found = photos.indexWhere((photo) => photo.id == currentId);
    index = found == -1 ? index.clamp(0, photos.length - 1) : found;
  }
}
