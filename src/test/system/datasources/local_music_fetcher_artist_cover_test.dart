import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mucke/system/datasources/local_music_fetcher_impl.dart';
import 'package:mucke/system/datasources/music_data_source_contract.dart';
import 'package:mucke/system/datasources/settings_data_source.dart';
import 'package:mucke/system/models/album_model.dart';
import 'package:mucke/system/models/artist_model.dart';
import 'package:mucke/system/models/song_model.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _FakeSettingsDataSource implements SettingsDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMusicDataSource implements MusicDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePathProviderPlatform extends PathProviderPlatform {
  _FakePathProviderPlatform(this.supportPath);

  final String supportPath;

  @override
  Future<String?> getApplicationSupportPath() async => supportPath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory library;
  late Directory supportDir;
  late LocalMusicFetcherImpl fetcher;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('mucke_artist_scan_test');
    library = Directory(p.join(tempDir.path, 'Library'))..createSync();
    supportDir = Directory(p.join(tempDir.path, 'Support'))..createSync();
    PathProviderPlatform.instance = _FakePathProviderPlatform(supportDir.path);
    fetcher = LocalMusicFetcherImpl(
      _FakeSettingsDataSource(),
      _FakeMusicDataSource(),
    );
  });

  tearDown(() {
    tempDir.deleteSync(recursive: true);
  });

  AlbumModel album({int id = 1, String artist = 'Album Artist'}) =>
      AlbumModel(id: id, title: 'Album', artist: artist);

  SongModel song(String path, {int albumId = 1}) => SongModel(
        title: 'Song',
        album: 'Album',
        albumId: albumId,
        artist: 'Track Artist',
        blockLevel: 0,
        path: path,
        duration: const Duration(minutes: 3),
        discNumber: 1,
        next: false,
        previous: false,
        trackNumber: 1,
        likeCount: 0,
        playCount: 0,
        timeAdded: DateTime.fromMillisecondsSinceEpoch(0),
        lastModified: DateTime.fromMillisecondsSinceEpoch(0),
      );

  String songFile(String relativePath) {
    final file = File(p.join(library.path, relativePath))
      ..createSync(recursive: true);
    return file.path;
  }

  void writeCover(String directory, String filename) {
    final image = img.Image(width: 2, height: 2);
    img.fill(image, color: img.ColorRgb8(200, 40, 40));
    File(p.join(directory, filename)).writeAsBytesSync(img.encodePng(image));
  }

  test('caches a detected cover and derives its accent color', () async {
    final artistDir = Directory(p.join(library.path, 'Artist'))..createSync();
    writeCover(artistDir.path, 'artist.jpg');
    final songs = [
      song(songFile(p.join('Artist', 'One.mp3'))),
      song(songFile(p.join('Artist', 'Two.mp3'))),
    ];

    final result = await fetcher.updateArtistCovers(
      [const ArtistModel(id: 7, name: 'Album Artist')],
      [album()],
      songs,
      [],
      [library.path],
    );

    final artist = result.single;
    expect(artist.coverPath, p.join(supportDir.path, 'covers', 'artist_7'));
    expect(artist.color, isNotNull);
    expect(artist.customCover, isFalse);
    expect(
      File(artist.coverPath!).readAsBytesSync(),
      File(p.join(artistDir.path, 'artist.jpg')).readAsBytesSync(),
    );
  });

  test('uses configured artist picture file stems', () async {
    final artistDir = Directory(p.join(library.path, 'Artist'))..createSync();
    writeCover(artistDir.path, 'cover.png');
    final songs = [song(songFile(p.join('Artist', 'Song.mp3')))];

    final result = await fetcher.updateArtistCovers(
      [const ArtistModel(id: 7, name: 'Album Artist')],
      [album()],
      songs,
      [],
      [library.path],
      artistCoverFileStems: 'cover',
    );

    expect(
      File(result.single.coverPath!).readAsBytesSync(),
      File(p.join(artistDir.path, 'cover.png')).readAsBytesSync(),
    );
  });

  test('combines song votes across albums by album artist', () async {
    final firstDir = Directory(p.join(library.path, 'First'))..createSync();
    final secondDir = Directory(p.join(library.path, 'Second'))..createSync();
    writeCover(firstDir.path, 'artist.jpg');
    writeCover(secondDir.path, 'artist.png');
    final songs = [
      song(songFile(p.join('First', 'One.mp3')), albumId: 1),
      song(songFile(p.join('First', 'Two.mp3')), albumId: 1),
      song(songFile(p.join('Second', 'Three.mp3')), albumId: 2),
    ];

    final result = await fetcher.updateArtistCovers(
      [const ArtistModel(id: 7, name: 'Album Artist')],
      [album(id: 1), album(id: 2)],
      songs,
      [],
      [library.path],
    );

    expect(
      File(result.single.coverPath!).readAsBytesSync(),
      File(p.join(firstDir.path, 'artist.jpg')).readAsBytesSync(),
    );
  });

  test('re-detects an automatic cover on a later scan', () async {
    final artistDir = Directory(p.join(library.path, 'Artist'))..createSync();
    writeCover(artistDir.path, 'artist.jpg');
    final songPath = songFile(p.join('Artist', 'Song.mp3'));
    const previous = ArtistModel(
      id: 7,
      name: 'Album Artist',
      coverPath: '/cached/old-artist',
      color: Color(0xff112233),
    );

    final result = await fetcher.updateArtistCovers(
      [previous],
      [album()],
      [song(songPath)],
      [previous],
      [library.path],
    );

    expect(result.single.coverPath, isNot(previous.coverPath));
    expect(File(result.single.coverPath!).existsSync(), isTrue);
  });

  test('preserves a custom cover during a rescan', () async {
    final artistDir = Directory(p.join(library.path, 'Artist'))..createSync();
    writeCover(artistDir.path, 'artist.jpg');
    const existing = ArtistModel(
      id: 7,
      name: 'Album Artist',
      coverPath: '/custom/artist.jpg',
      color: Color(0xff112233),
      customCover: true,
    );

    final result = await fetcher.updateArtistCovers(
      [const ArtistModel(id: 7, name: 'Album Artist')],
      [album()],
      [song(songFile(p.join('Artist', 'Song.mp3')))],
      [existing],
      [library.path],
    );

    expect(result.single, existing);
  });

  test('clears an automatic cover when detection finds no image', () async {
    const existing = ArtistModel(
      id: 7,
      name: 'Album Artist',
      coverPath: '/cached/artist',
      color: Color(0xff112233),
    );
    final songPath = songFile(p.join('Artist', 'Song.mp3'));
    final cachedCover = File(p.join(supportDir.path, 'covers', 'artist_7'))
      ..createSync(recursive: true)
      ..writeAsBytesSync([1]);

    final result = await fetcher.updateArtistCovers(
      [existing],
      [album()],
      [song(songPath)],
      [existing],
      [library.path],
    );

    expect(result.single.coverPath, isNull);
    expect(result.single.color, isNull);
    expect(result.single.customCover, isFalse);
    expect(cachedCover.existsSync(), isFalse);
  });

  test('ignores an unreadable detected image and clears the cover', () async {
    final artistDir = Directory(p.join(library.path, 'Artist'))..createSync();
    File(p.join(artistDir.path, 'artist.jpg'))
        .writeAsStringSync('not an image');

    final result = await fetcher.updateArtistCovers(
      [const ArtistModel(id: 7, name: 'Album Artist')],
      [album()],
      [song(songFile(p.join('Artist', 'Song.mp3')))],
      [],
      [library.path],
    );

    expect(result.single.coverPath, isNull);
    expect(result.single.color, isNull);
  });
}
