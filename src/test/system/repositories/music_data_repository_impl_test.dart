import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as dart_ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mucke/domain/entities/cover_crop.dart';
import 'package:mucke/system/datasources/library_scan_result.dart';
import 'package:mucke/system/datasources/local_music_fetcher.dart';
import 'package:mucke/system/datasources/music_data_source_contract.dart';
import 'package:mucke/system/datasources/playlist_data_source.dart';
import 'package:mucke/system/models/album_model.dart';
import 'package:mucke/system/models/artist_model.dart';
import 'package:mucke/system/models/playlist_model.dart';
import 'package:mucke/system/models/smart_list_model.dart';
import 'package:mucke/system/models/song_model.dart';

import 'package:mucke/system/repositories/music_data_repository_impl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:rxdart/rxdart.dart';

/// In-memory fake of the database-facing data source that only provides what
/// the repository constructor and the custom cover cleanup need.
class _FakeMusicDataSource implements MusicDataSource {
  _FakeMusicDataSource({
    List<AlbumModel>? albums,
    List<SongModel>? songs,
    List<ArtistModel>? artists,
  })  : albums = albums ?? [],
        songs = songs ?? [],
        artists = artists ?? [];

  final List<AlbumModel> albums;
  final List<SongModel> songs;
  final List<ArtistModel> artists;

  @override
  Stream<List<AlbumModel>> get albumStream => BehaviorSubject.seeded(albums);

  @override
  Stream<List<SongModel>> get songStream => BehaviorSubject.seeded(songs);

  @override
  Stream<Set<String>> get blockedFilesStream =>
      BehaviorSubject.seeded(<String>{});

  @override
  Stream<List<ArtistModel>> get artistStream =>
      BehaviorSubject.seeded(artists);

  @override
  Future<List<AlbumModel>> getAlbums() async => albums;

  @override
  Future<List<ArtistModel>> getArtists() async => artists;

  @override
  Future<List<SongModel>> getSongs() async => songs;

  @override
  Stream<List<SongModel>> getAlbumSongStream(AlbumModel album) =>
      BehaviorSubject.seeded(
        songs.where((s) => s.albumId == album.id).toList(),
      );

  AlbumModel? updatedAlbum;

  @override
  Future<void> updateAlbumCover(
    AlbumModel album, {
    required String? albumArtPath,
    required dart_ui.Color? color,
    required bool customCover,
  }) async {
    updatedAlbum = album.copyWith(
      albumArtPath: albumArtPath,
      color: color,
      customCover: customCover,
    );
  }

  ArtistModel? updatedArtist;

  @override
  Future<void> updateArtistCover(
    ArtistModel artist, {
    required String? coverPath,
    required dart_ui.Color? color,
    required bool customCover,
  }) async {
    updatedArtist = artist.withCover(
      coverPath: coverPath,
      color: color,
      customCover: customCover,
    );
    artists.removeWhere((a) => a.id == artist.id);
    artists.add(updatedArtist!);
  }

  @override
  Future<AlbumOfDay?> getAlbumOfDay() async => null;

  @override
  Future<void> setAlbumOfDay(AlbumOfDay albumOfDay) async {}

  @override
  Future<ArtistOfDay?> getArtistOfDay() async => null;

  @override
  Future<void> setArtistOfDay(ArtistOfDay artistOfDay) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePlaylistDataSource implements PlaylistDataSource {
  @override
  Stream<List<PlaylistModel>> get playlistsStream =>
      BehaviorSubject.seeded([]);

  @override
  Stream<List<SmartListModel>> get smartListsStream =>
      BehaviorSubject.seeded([]);

  @override
  Stream<List<SongModel>> getPlaylistSongStream(PlaylistModel playlist) =>
      BehaviorSubject.seeded([]);

  @override
  Stream<List<SongModel>> getSmartListSongStream(SmartListModel smartList) =>
      BehaviorSubject.seeded([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLocalMusicFetcher implements LocalMusicFetcher {
  @override
  ValueStream<int?> get fileNumStream => BehaviorSubject.seeded(null);

  @override
  ValueStream<int?> get progressStream => BehaviorSubject.seeded(null);

  @override
  Future<LibraryScanResult> getLocalMusic({bool force = false}) async {
    throw UnimplementedError();
  }
}

/// Minimal path_provider stand-in so the cleanup runs on a temp directory.
class _FakePathProviderPlatform extends PathProviderPlatform {
  _FakePathProviderPlatform(this.supportPath);

  final String supportPath;

  @override
  Future<String?> getApplicationSupportPath() async => supportPath;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('processCoverImage', () {
    test('returns a full-size JPEG and its accent color without a crop', () {
      final image = img.Image(width: 400, height: 200);
      img.fill(image, color: img.ColorRgb8(200, 40, 40));

      final processed = processCoverImage(img.encodePng(image));

      final cover = img.decodeJpg(processed.jpegBytes)!;
      expect(cover.width, 400);
      expect(cover.height, 200);
      expect(processed.accentColor >> 24, 0xFF);
    });

    test('uses the same full-image processing for CoverCrop.full', () {
      final image = img.Image(width: 400, height: 200);
      img.fill(image, color: img.ColorRgb8(200, 40, 40));

      final processed = processCoverImage(
        img.encodePng(image),
        crop: CoverCrop.full,
      );

      final cover = img.decodeJpg(processed.jpegBytes)!;
      expect(cover.width, 400);
      expect(cover.height, 200);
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
      expect(
        () => processCoverImage(Uint8List.fromList([1, 2, 3])),
        throwsArgumentError,
      );
    });
  });

  group('setAlbumCover', () {
    late Directory supportDir;
    late _FakeMusicDataSource musicDataSource;
    late MusicDataRepositoryImpl repository;

    setUp(() {
      supportDir = Directory.systemTemp.createTempSync('mucke_cover_test');
      PathProviderPlatform.instance =
          _FakePathProviderPlatform(supportDir.path);
      musicDataSource = _FakeMusicDataSource(
        albums: [_albumWithCover(7, '/music/existing-cover.jpg')],
        songs: [_songWithCover(7, '/music/existing-cover.jpg')],
      );
      repository = MusicDataRepositoryImpl(
        _FakeLocalMusicFetcher(),
        musicDataSource,
        _FakePlaylistDataSource(),
      );
    });

    tearDown(() {
      supportDir.deleteSync(recursive: true);
    });

    test('stores a full landscape image when no crop is selected', () async {
      final image = img.Image(width: 2000, height: 1000);
      img.fill(image, color: img.ColorRgb8(200, 40, 40));

      await repository.setAlbumCover(
        musicDataSource.albums.single,
        img.encodePng(image),
      );

      final coverPath = musicDataSource.updatedAlbum!.albumArtPath!;
      expect(p.dirname(coverPath), '${supportDir.path}/covers');
      expect(p.basename(coverPath), startsWith('custom_7_'));
      final cover = img.decodeJpg(File(coverPath).readAsBytesSync())!;
      expect(cover.width, 1024);
      expect(cover.height, 512);
    });

    test('resetAlbumCover falls back to the legacy automatic cover', () async {
      final defaultCover = File('${supportDir.path}/7')
        ..createSync(recursive: true);
      final image = img.Image(width: 2, height: 2);
      img.fill(image, color: img.ColorRgb8(200, 40, 40));
      defaultCover.writeAsBytesSync(img.encodePng(image));

      await repository.resetAlbumCover(musicDataSource.albums.single);

      expect(musicDataSource.updatedAlbum!.albumArtPath, defaultCover.path);
      expect(musicDataSource.updatedAlbum!.customCover, isFalse);
      expect(musicDataSource.updatedAlbum!.color, isNotNull);
    });

    test('stores the selected rectangle and updates the album and songs',
        () async {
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

      await repository.setAlbumCover(
        musicDataSource.albums.single,
        img.encodePng(image),
        crop: const CoverCrop(
          left: 0.25,
          top: 0.25,
          right: 0.75,
          bottom: 0.75,
        ),
      );

      final coverPath = musicDataSource.updatedAlbum!.albumArtPath!;
      expect(p.dirname(coverPath), '${supportDir.path}/covers');
      expect(p.basename(coverPath), startsWith('custom_7_'));
      final cover = img.decodeJpg(File(coverPath).readAsBytesSync())!;
      expect(cover.width, 200);
      expect(cover.height, 100);
      expect(musicDataSource.updatedAlbum!.customCover, isTrue);
    });
  });

  group('artist covers', () {
    late Directory supportDir;
    late _FakeMusicDataSource musicDataSource;
    late MusicDataRepositoryImpl repository;

    setUp(() {
      supportDir = Directory.systemTemp.createTempSync('mucke_artist_covers_test');
      PathProviderPlatform.instance =
          _FakePathProviderPlatform(supportDir.path);
      musicDataSource = _FakeMusicDataSource(
        artists: [
          const ArtistModel(id: 7, name: 'Artist'),
        ],
      );
      repository = MusicDataRepositoryImpl(
        _FakeLocalMusicFetcher(),
        musicDataSource,
        _FakePlaylistDataSource(),
      );
    });

    tearDown(() {
      supportDir.deleteSync(recursive: true);
    });

    test('setArtistCover crops and stores a custom cover', () async {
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

      await repository.setArtistCover(
        musicDataSource.artists.single,
        img.encodePng(image),
        crop: const CoverCrop(
          left: 0.25,
          top: 0.25,
          right: 0.75,
          bottom: 0.75,
        ),
      );

      final updatedArtist = musicDataSource.updatedArtist!;
      final coverPath = updatedArtist.coverPath!;
      expect(
        p.basename(coverPath),
        startsWith('custom_artist_7_'),
      );
      final cover = img.decodeJpg(File(coverPath).readAsBytesSync())!;
      expect(cover.width, 200);
      expect(cover.height, 100);
      expect(updatedArtist.customCover, isTrue);
      expect(updatedArtist.color, isNotNull);
    });

    test('resetArtistCover restores the new scanner cover and its color', () async {
      final defaultCover = File('${supportDir.path}/covers/artist_7')
        ..createSync(recursive: true);
      final image = img.Image(width: 2, height: 2);
      img.fill(image, color: img.ColorRgb8(200, 40, 40));
      defaultCover.writeAsBytesSync(img.encodePng(image));
      musicDataSource.artists[0] = const ArtistModel(
        id: 7,
        name: 'Artist',
        coverPath: '/custom/artist.jpg',
        color: dart_ui.Color(0xff112233),
        customCover: true,
      );

      await repository.resetArtistCover(musicDataSource.artists.single);

      final updatedArtist = musicDataSource.updatedArtist!;
      expect(updatedArtist.coverPath, defaultCover.path);
      expect(updatedArtist.color, isNotNull);
      expect(updatedArtist.customCover, isFalse);
    });

    test('resetArtistCover falls back to the legacy scanner cover', () async {
      final defaultCover = File('${supportDir.path}/artist_covers/7')
        ..createSync(recursive: true);
      final image = img.Image(width: 2, height: 2);
      img.fill(image, color: img.ColorRgb8(200, 40, 40));
      defaultCover.writeAsBytesSync(img.encodePng(image));
      musicDataSource.artists[0] = const ArtistModel(
        id: 7,
        name: 'Artist',
        coverPath: '/custom/artist.jpg',
        customCover: true,
      );

      await repository.resetArtistCover(musicDataSource.artists.single);

      expect(musicDataSource.updatedArtist!.coverPath, defaultCover.path);
      expect(musicDataSource.updatedArtist!.customCover, isFalse);
    });

    test('resetArtistCover clears the cover when no scanner cover exists',
        () async {
      musicDataSource.artists[0] = const ArtistModel(
        id: 7,
        name: 'Artist',
        coverPath: '/custom/artist.jpg',
        color: dart_ui.Color(0xff112233),
        customCover: true,
      );

      await repository.resetArtistCover(musicDataSource.artists.single);

      final updatedArtist = musicDataSource.updatedArtist!;
      expect(updatedArtist.coverPath, isNull);
      expect(updatedArtist.color, isNull);
      expect(updatedArtist.customCover, isFalse);
    });

    test('setArtistCover preserves an imported accent color', () async {
      final image = img.Image(width: 2, height: 2);
      img.fill(image, color: img.ColorRgb8(200, 40, 40));

      await repository.setArtistCover(
        musicDataSource.artists.single,
        img.encodePng(image),
        color: 0xff112233,
      );

      final updatedArtist = musicDataSource.updatedArtist!;
      expect(updatedArtist.color, const dart_ui.Color(0xff112233));
      expect(updatedArtist.customCover, isTrue);
    });

    test('setArtistCover rejects an invalid image', () async {
      await expectLater(
        repository.setArtistCover(
          musicDataSource.artists.single,
          Uint8List.fromList([1, 2, 3]),
        ),
        throwsArgumentError,
      );
      expect(musicDataSource.updatedArtist, isNull);
    });
  });

  group('cleanupCustomCovers', () {
    late Directory supportDir;
    late Directory coversDir;
    late _FakeMusicDataSource musicDataSource;
    late MusicDataRepositoryImpl repository;

    setUp(() {
      supportDir = Directory.systemTemp.createTempSync('mucke_covers_test');
      coversDir = Directory('${supportDir.path}/covers')..createSync();
      PathProviderPlatform.instance =
          _FakePathProviderPlatform(supportDir.path);
    });

    tearDown(() {
      supportDir.deleteSync(recursive: true);
    });

    MusicDataRepositoryImpl buildRepository() {
      musicDataSource = _FakeMusicDataSource();
      return MusicDataRepositoryImpl(
        _FakeLocalMusicFetcher(),
        musicDataSource,
        _FakePlaylistDataSource(),
      );
    }

    test('deletes custom covers that are not referenced by the database',
        () async {
      repository = buildRepository();
      final referenced = File('${coversDir.path}/custom_1_a.jpg')
        ..writeAsBytesSync([1]);
      final stale = File('${coversDir.path}/custom_1_b.jpg')
        ..writeAsBytesSync([2]);
      musicDataSource.albums.add(_albumWithCover(1, referenced.path));

      await repository.cleanupCustomCovers();

      expect(referenced.existsSync(), isTrue);
      expect(stale.existsSync(), isFalse);
    });

    test('keeps covers referenced by songs even when the album lost them',
        () async {
      repository = buildRepository();
      final songCover = File('${coversDir.path}/custom_1_a.jpg')
        ..writeAsBytesSync([1]);
      musicDataSource.songs.add(_songWithCover(1, songCover.path));

      await repository.cleanupCustomCovers();

      expect(songCover.existsSync(), isTrue);
    });

    test('keeps custom covers referenced by artists', () async {
      repository = buildRepository();
      final artistCover = File('${coversDir.path}/custom_artist_7_a.jpg')
        ..writeAsBytesSync([1]);
      musicDataSource.artists.add(
        ArtistModel(id: 7, name: 'Artist', coverPath: artistCover.path),
      );

      await repository.cleanupCustomCovers();

      expect(artistCover.existsSync(), isTrue);
    });

    test('ignores files that are not custom covers', () async {
      repository = buildRepository();
      final defaultCover = File('${coversDir.path}/1')..writeAsBytesSync([1]);

      await repository.cleanupCustomCovers();

      expect(defaultCover.existsSync(), isTrue);
    });

    test('keeps covers written after the reference snapshot was taken',
        () async {
      repository = buildRepository();
      final newCover = File('${coversDir.path}/custom_2_new.jpg')
        ..writeAsBytesSync([1]);
      final cleanup = repository.cleanupCustomCovers();
      // Emulate an edit running concurrently with the cleanup: the file is
      // written after the cleanup collected the (empty) reference snapshot.
      await Future<void>.delayed(const Duration(milliseconds: 20));
      newCover.writeAsBytesSync([2]);
      await cleanup;

      expect(newCover.existsSync(), isTrue);
    });

    test('does nothing when the covers directory does not exist', () async {
      repository = buildRepository();
      coversDir.deleteSync();

      await repository.cleanupCustomCovers();
    });
  });
}

AlbumModel _albumWithCover(int id, String path) => AlbumModel(
      id: id,
      title: 'Album $id',
      artist: 'Artist',
      albumArtPath: path,
    );

SongModel _songWithCover(int albumId, String path) => SongModel(
      album: 'Album $albumId',
      albumId: albumId,
      artist: 'Artist',
      blockLevel: 0,
      duration: const Duration(milliseconds: 1000),
      path: '/music/song_$albumId.mp3',
      title: 'Song',
      likeCount: 0,
      playCount: 0,
      discNumber: 1,
      next: false,
      previous: false,
      timeAdded: DateTime.fromMillisecondsSinceEpoch(0),
      trackNumber: 1,
      albumArtPath: path,
      color: null,
      year: null,
      lastModified: DateTime(2021),
    );
