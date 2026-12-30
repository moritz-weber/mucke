import 'dart:collection';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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

Future<Directory> coversDirectory() async {
  final supportDir = await getApplicationSupportDirectory();
  return Directory(p.join(supportDir.path, 'covers'));
}

Future<String> automaticAlbumCoverPath(int albumId) async {
  final coversDir = await coversDirectory();
  return p.join(coversDir.path, 'album_$albumId');
}

Future<String> automaticArtistCoverPath(int artistId) async {
  final coversDir = await coversDirectory();
  return p.join(coversDir.path, 'artist_$artistId');
}

Future<String> legacyAlbumCoverPath(int albumId) async {
  final supportDir = await getApplicationSupportDirectory();
  return p.join(supportDir.path, '$albumId');
}

Future<String> legacyArtistCoverPath(int artistId) async {
  final supportDir = await getApplicationSupportDirectory();
  return p.join(supportDir.path, 'artist_covers', '$artistId');
}

Future<String> customAlbumCoverPath(int albumId, DateTime timestamp) =>
    _customCoverPath('custom_$albumId', timestamp);

Future<String> customArtistCoverPath(int artistId, DateTime timestamp) =>
    _customCoverPath('custom_artist_$artistId', timestamp);

Future<String> _customCoverPath(String fileStem, DateTime timestamp) async {
  final coversDir = await coversDirectory();
  return p.join(
    coversDir.path,
    '${fileStem}_${timestamp.millisecondsSinceEpoch}.jpg',
  );
}

Future<String?> defaultAlbumCoverPath(int albumId) async {
  return _firstExistingFile([
    await automaticAlbumCoverPath(albumId),
    await legacyAlbumCoverPath(albumId),
  ]);
}

Future<String?> defaultArtistCoverPath(int artistId) async {
  return _firstExistingFile([
    await automaticArtistCoverPath(artistId),
    await legacyArtistCoverPath(artistId),
  ]);
}

String? _firstExistingFile(List<String> paths) {
  for (final path in paths) {
    if (File(path).existsSync()) return path;
  }
  return null;
}

/// Derives the accent color of the image encoded in [imageBytes].
///
/// Meant to be run via `compute`, since decoding the image is expensive.
int? accentColorOfImage(Uint8List imageBytes) {
  img.Image? decoded;
  try {
    decoded = img.decodeImage(imageBytes);
  } catch (_) {
    return null;
  }
  if (decoded == null) return null;
  return getBackgroundColor(decoded).toARGB32();
}
