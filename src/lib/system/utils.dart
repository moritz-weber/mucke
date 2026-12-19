import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../constants.dart';
import '../domain/entities/cover_crop.dart';

int? parseYear(String? yearString) {
  if (yearString == null || yearString == '') {
    return null;
  }

  try {
    return int.parse(yearString);
  } on FormatException {
    return int.parse(yearString.split('-')[0]);
  }
}

/// Try to find an appropriate background color for the image
Color getBackgroundColor(img.Image image) {
  final thumbnailWidth = min(64, image.width);
  image = img.quantize(
    img.copyResize(image, width: thumbnailWidth),
    numberOfColors: 16,
    method: img.QuantizeMethod.octree,
  );
  image = image.convert(format: img.Format.uint8, numChannels: 3);
  final data = image.getBytes(order: img.ChannelOrder.rgb);
  final counts = HashMap<Color, int>();
  for (var i = 0; i < data.length; i += 3) {
    final argb = Color.fromARGB(255, data[i], data[i + 1], data[i + 2]);
    counts[argb] = (counts[argb] ?? 0) + 1;
  }

  num maxWeight = -1;
  Color maxColor = counts.keys.first;
  for (final e in counts.entries) {
    final weight = colorWeight(e.key, e.value);
    if (weight > maxWeight) {
      maxWeight = weight;
      maxColor = e.key;
    }
  }
  return maxColor;
}

/// This function weighs colors and gives them a rating.
/// The higher the rating the better it works as an accent color
/// It prefers colors that are contained a lot in the image.
/// Colors that are really colorful (i.e. have a lot of saturation)
/// are weighted more than grayscale colors and colors that are too light
/// or too dark are weighted down.
num colorWeight(Color color, int count) {
  final hslColor = HSLColor.fromColor(color);
  return count * pow(hslColor.saturation, 2) * (0.55 - (hslColor.lightness - 0.55).abs());
}

/// Crops [image] to a centered square and downscales it to at most
/// [maxSize] pixels per side.
img.Image squareCoverImage(img.Image image, {int maxSize = MAX_COVER_SIZE}) {
  final side = min(image.width, image.height);
  var cover = img.copyCrop(
    image,
    x: (image.width - side) ~/ 2,
    y: (image.height - side) ~/ 2,
    width: side,
    height: side,
  );
  if (cover.width > maxSize) {
    cover = img.copyResize(cover, width: maxSize, height: maxSize);
  }
  return cover;
}

/// A cover image prepared for storage, together with its accent color.
class ProcessedCover {
  const ProcessedCover({required this.jpegBytes, required this.accentColor});

  /// The cropped, downscaled cover encoded as JPEG.
  final Uint8List jpegBytes;

  /// ARGB value of the accent color derived from the cover.
  final int accentColor;
}

/// Decodes [imageBytes], crops it to [crop], downscales it, encodes it as
/// JPEG and derives its accent color. Without [crop], uses a centered square.
///
/// Decoding and resizing a full-size photo is too slow for the main isolate,
/// so this is meant to be run via `compute`.
ProcessedCover processCoverImage(
  Uint8List imageBytes, {
  CoverCrop? crop,
}) {
  final decoded = _decode(imageBytes);
  if (decoded == null) {
    throw ArgumentError('Could not decode the picked cover image');
  }

  final cover = crop == null
      ? squareCoverImage(decoded)
      : _selectedCoverImage(decoded, crop);
  return ProcessedCover(
    jpegBytes: img.encodeJpg(cover, quality: 90),
    accentColor: getBackgroundColor(cover).toARGB32(),
  );
}

img.Image _selectedCoverImage(img.Image image, CoverCrop crop) {
  final selection = crop.toRect();
  final width = (selection.width * image.width).round().clamp(1, image.width);
  final height = (selection.height * image.height).round().clamp(1, image.height);
  final left = (selection.left * image.width).floor().clamp(0, image.width - width);
  final top = (selection.top * image.height).floor().clamp(0, image.height - height);

  var cover = img.copyCrop(
    image,
    x: left,
    y: top,
    width: width,
    height: height,
  );
  final longestSide = max(cover.width, cover.height);
  if (longestSide > MAX_COVER_SIZE) {
    final scale = MAX_COVER_SIZE / longestSide;
    cover = img.copyResize(
      cover,
      width: max(1, (cover.width * scale).round()),
      height: max(1, (cover.height * scale).round()),
    );
  }
  return cover;
}

/// Derives the accent color of the image encoded in [imageBytes].
///
/// Meant to be run via `compute`, since decoding the image is expensive.
int? accentColorOfImage(Uint8List imageBytes) {
  final decoded = _decode(imageBytes);
  if (decoded == null) return null;
  return getBackgroundColor(decoded).toARGB32();
}

/// Decodes [bytes], returning `null` for data that is not a supported image.
img.Image? _decode(Uint8List bytes) {
  try {
    return img.decodeImage(bytes);
  } catch (_) {
    // The image package throws for some malformed inputs instead of returning
    // null.
    return null;
  }
}
