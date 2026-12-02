import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:koiflame_frames/logic/pin.dart';
import 'package:koiflame_frames/logic/slideshow_playlist.dart';
import 'package:koiflame_frames/models/photo.dart';

Photo _photo(String id) {
  return Photo(
    id: id,
    albumId: 'album',
    storagePath: 'album/$id.jpg',
    uploadedBy: 'user',
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

void main() {
  test('normalizes a spoken PIN', () {
    expect(normalizePin('ab c-23 4'), 'ABC234');
    expect(isCompletePin('ABC234'), isTrue);
    expect(isCompletePin('ABC23'), isFalse);
    expect(isCompletePin('ABC121'), isFalse);
    expect(formatPin('ABC234'), 'ABC 234');
  });

  test('first fill can shuffle and later photos play next', () {
    final playlist = SlideshowPlaylist(shuffle: true, random: Random(1));
    playlist.merge([_photo('a'), _photo('b'), _photo('c')]);
    expect(playlist.photos, hasLength(3));
    final order = playlist.photos.map((photo) => photo.id).toList();

    final added = playlist.merge([...playlist.photos, _photo('d')]);
    expect(added, ['d']);
    expect(
      playlist.photos.map((photo) => photo.id).toList(),
      [...order]
          .take(playlist.index + 1)
          .followedBy(['d'])
          .followedBy(order.skip(playlist.index + 1)),
    );
    playlist.advance();
    expect(playlist.current?.id, 'd');
  });

  test('a removed photo drops out without jumping the rest', () {
    final playlist = SlideshowPlaylist(shuffle: false);
    playlist.merge([_photo('a'), _photo('b'), _photo('c')]);
    playlist.advance();
    expect(playlist.current?.id, 'b');
    playlist.merge([_photo('a'), _photo('c')]);
    expect(playlist.photos.map((photo) => photo.id), ['a', 'c']);
    expect(playlist.current?.id, 'c');
  });

  test('an empty album stays empty', () {
    final playlist = SlideshowPlaylist(shuffle: false);
    expect(playlist.merge(const []), isEmpty);
    expect(playlist.current, isNull);
    playlist.advance();
    expect(playlist.current, isNull);
  });
}
