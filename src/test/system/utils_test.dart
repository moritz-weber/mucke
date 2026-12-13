import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mucke/system/utils.dart';

void main() {
  group('squareCoverImage', () {
    test('crops a landscape image to a centered square', () {
      final image = img.Image(width: 200, height: 100);

      final cover = squareCoverImage(image);

      expect(cover.width, 100);
      expect(cover.height, 100);
    });

    test('crops a portrait image to a centered square', () {
      final image = img.Image(width: 100, height: 300);

      final cover = squareCoverImage(image);

      expect(cover.width, 100);
      expect(cover.height, 100);
    });

    test('downscales images larger than the maximum size', () {
      final image = img.Image(width: 3000, height: 2000);

      final cover = squareCoverImage(image, maxSize: 1024);

      expect(cover.width, 1024);
      expect(cover.height, 1024);
    });

    test('keeps small square images at their original size', () {
      final image = img.Image(width: 300, height: 300);

      final cover = squareCoverImage(image, maxSize: 1024);

      expect(cover.width, 300);
      expect(cover.height, 300);
    });
  });

  group('processCoverImage', () {
    test('returns a square JPEG and its accent color', () {
      final image = img.Image(width: 400, height: 200);
      img.fill(image, color: img.ColorRgb8(200, 40, 40));

      final processed = processCoverImage(img.encodePng(image));

      final cover = img.decodeJpg(processed.jpegBytes)!;
      expect(cover.width, 200);
      expect(cover.height, 200);
      expect(processed.accentColor >> 24, 0xFF);
    });

    test('throws for undecodable bytes', () {
      expect(() => processCoverImage(Uint8List.fromList([1, 2, 3])), throwsArgumentError);
    });
  });

  group('accentColorOfImage', () {
    test('returns null for undecodable bytes', () {
      expect(accentColorOfImage(Uint8List.fromList([1, 2, 3])), isNull);
    });
  });
}
