import 'dart:typed_data';

import 'package:image/image.dart' as img;

class PhotoTooLargeException implements Exception {
  const PhotoTooLargeException();
}

class UnsupportedPhotoException implements Exception {
  const UnsupportedPhotoException();
}

const _maxBytes = 9 * 1024 * 1024;
const _maxEdge = 1920;

/// Shrinks a photo to a frame-sized JPEG. Safe to call from the UI isolate
/// after a frame has been painted.
Uint8List preparePhotoBytes(List<int> input) {
  if (input.length > 30 * 1024 * 1024) {
    throw const PhotoTooLargeException();
  }
  final bytes = input is Uint8List ? input : Uint8List.fromList(input);
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    if (_isJpeg(bytes) && bytes.length <= _maxBytes) return bytes;
    throw const UnsupportedPhotoException();
  }

  var output = decoded;
  if (decoded.width > _maxEdge || decoded.height > _maxEdge) {
    output = decoded.width >= decoded.height
        ? img.copyResize(decoded, width: _maxEdge)
        : img.copyResize(decoded, height: _maxEdge);
  }

  var encoded = Uint8List.fromList(img.encodeJpg(output, quality: 82));
  if (encoded.length > _maxBytes) {
    encoded = Uint8List.fromList(img.encodeJpg(output, quality: 60));
  }
  if (encoded.length > _maxBytes) throw const PhotoTooLargeException();
  return encoded;
}

bool _isJpeg(Uint8List bytes) =>
    bytes.length > 3 && bytes[0] == 0xFF && bytes[1] == 0xD8;
