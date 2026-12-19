import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mucke/domain/entities/cover_crop.dart';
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

    test('crops the selected rectangle without making it square', () {
      final image = img.Image(width: 400, height: 200);
      img.fill(image, color: img.ColorRgb8(200, 40, 40));
      img.fillRect(
        image,
        x1: 100,
        y1: 50,
        x2: 299,
        y2: 149,
        color: img.ColorRgb8(20, 80, 180),
        alphaBlend: false,
      );

      final processed = processCoverImage(
        img.encodePng(image),
        crop: const CoverCrop(left: 0.25, top: 0.25, right: 0.75, bottom: 0.75),
      );

      final cover = img.decodeJpg(processed.jpegBytes)!;
      expect(cover.width, 200);
      expect(cover.height, 100);
      final pixel = cover.getPixel(100, 50);
      expect(pixel.b, greaterThan(150));
      expect(pixel.r, lessThan(50));
    });

    test('downscales a rectangular crop while preserving its aspect ratio', () {
      final image = img.Image(width: 2000, height: 2000);
      img.fill(image, color: img.ColorRgb8(200, 40, 40));

      final processed = processCoverImage(
        img.encodePng(image),
        crop: const CoverCrop(left: 0, top: 0, right: 1, bottom: 0.5),
      );

      final cover = img.decodeJpg(processed.jpegBytes)!;
      expect(cover.width, 1024);
      expect(cover.height, 512);
    });

    test('keeps extremely narrow resized crops at least one pixel wide', () {
      final image = img.Image(width: 10000, height: 10000);
      img.fill(image, color: img.ColorRgb8(200, 40, 40));

      final processed = processCoverImage(
        img.encodePng(image),
        crop: const CoverCrop(left: 0, top: 0, right: 0.0001, bottom: 1),
      );

      final cover = img.decodeJpg(processed.jpegBytes)!;
      expect(cover.width, 1);
      expect(cover.height, 1024);
    });

    test('does not upscale narrow crops when deriving the accent color', () {
      final image = img.Image(width: 10000, height: 10000);
      img.fill(image, color: img.ColorRgb8(20, 80, 180));

      final processed = processCoverImage(
        img.encodePng(image),
        crop: const CoverCrop(left: 0, top: 0, right: 0.0001, bottom: 1),
      );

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
