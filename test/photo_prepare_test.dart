import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:koiflame_frames/logic/photo_prepare.dart';

void main() {
  test('turns a png into a jpeg the frame can store', () {
    final source = img.Image(width: 80, height: 40);
    img.fill(source, color: img.ColorRgb8(196, 92, 46));
    final prepared = preparePhotoBytes(img.encodePng(source));
    expect(prepared[0], 0xFF);
    expect(prepared[1], 0xD8);
    expect(prepared.length, lessThan(200000));
  });

  test('rejects a file that is not a photo', () {
    expect(
      () => preparePhotoBytes([1, 2, 3, 4, 5, 6, 7, 8]),
      throwsA(isA<UnsupportedPhotoException>()),
    );
  });
}
