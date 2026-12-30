import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mucke/system/utils.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _FakePathProviderPlatform extends PathProviderPlatform {
  _FakePathProviderPlatform(this.supportPath);

  final String supportPath;

  @override
  Future<String?> getApplicationSupportPath() async => supportPath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory supportDir;

  setUp(() {
    supportDir = Directory.systemTemp.createTempSync('mucke_utils_test');
    PathProviderPlatform.instance = _FakePathProviderPlatform(supportDir.path);
  });

  tearDown(() => supportDir.deleteSync(recursive: true));

  test('builds automatic and custom cover paths under covers', () async {
    final timestamp = DateTime.fromMillisecondsSinceEpoch(123);

    expect(
      await automaticAlbumCoverPath(7),
      p.join(supportDir.path, 'covers', 'album_7'),
    );
    expect(
      await automaticArtistCoverPath(8),
      p.join(supportDir.path, 'covers', 'artist_8'),
    );
    expect(
      await customAlbumCoverPath(7, timestamp),
      p.join(supportDir.path, 'covers', 'custom_7_123.jpg'),
    );
    expect(
      await customArtistCoverPath(8, timestamp),
      p.join(supportDir.path, 'covers', 'custom_artist_8_123.jpg'),
    );
  });

  test('default cover lookup prefers the new path and supports legacy paths', () async {
    final newAlbumCover = File(p.join(supportDir.path, 'covers', 'album_7'))
      ..createSync(recursive: true);
    final legacyAlbumCover = File(p.join(supportDir.path, '7'))
      ..createSync(recursive: true);
    final legacyArtistCover = File(p.join(supportDir.path, 'artist_covers', '8'))
      ..createSync(recursive: true);

    expect(await defaultAlbumCoverPath(7), newAlbumCover.path);
    expect(await defaultArtistCoverPath(8), legacyArtistCover.path);

    await newAlbumCover.delete();
    expect(await defaultAlbumCoverPath(7), legacyAlbumCover.path);
  });

  test('accentColorOfImage returns null for undecodable bytes', () {
    expect(accentColorOfImage(Uint8List.fromList([1, 2, 3])), isNull);
  });

  test('accentColorOfImage derives a color from a valid image', () {
    final image = img.Image(width: 2, height: 2);
    img.fill(image, color: img.ColorRgb8(200, 40, 40));

    expect(accentColorOfImage(img.encodePng(image)), isNotNull);
  });
}
