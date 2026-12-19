import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:image/image.dart' as img;
import 'package:mucke/domain/entities/album.dart';
import 'package:mucke/domain/entities/app_data.dart';
import 'package:mucke/domain/repositories/music_data_repository.dart';
import 'package:mucke/system/datasources/drift_database.dart';
import 'package:mucke/system/datasources/library_scan_result.dart';
import 'package:mucke/system/datasources/local_music_fetcher.dart';
import 'package:mucke/system/models/album_model.dart';
import 'package:mucke/system/models/app_data_model.dart';
import 'package:mucke/system/models/artist_model.dart';
import 'package:mucke/system/models/song_model.dart';
import 'package:mucke/system/repositories/import_export_repository_impl.dart';
import 'package:mucke/system/repositories/music_data_repository_impl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:rxdart/rxdart.dart';

class _FakeLocalMusicFetcher implements LocalMusicFetcher {
  @override
  ValueStream<int?> get fileNumStream => BehaviorSubject.seeded(null);

  @override
  ValueStream<int?> get progressStream => BehaviorSubject.seeded(null);

  @override
  Future<LibraryScanResult> getLocalMusic({bool force = false}) async =>
      const LibraryScanResult();
}

class _FakeMusicDataRepository implements MusicDataRepository {
  final restored = <(Album, String, int?)>[];
  bool failNextRestore = false;

  @override
  Future<void> restoreAlbumCover(
    Album album, {
    required String imagePath,
    required int? color,
  }) async {
    if (failNextRestore) {
      failNextRestore = false;
      throw const FormatException('Test restore failure');
    }
    restored.add((album, imagePath, color));
  }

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
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory tempDir;
  late Directory supportDir;
  late MainDatabase sourceDb;
  late MainDatabase destinationDb;
  late ImportExportRepositoryImpl sourceRepository;
  late ImportExportRepositoryImpl destinationRepository;
  late _FakeMusicDataRepository destinationMusicRepository;
  late Uint8List coverBytes;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mucke_import_export_test');
    supportDir = Directory('${tempDir.path}/support')..createSync();
    PathProviderPlatform.instance = _FakePathProviderPlatform(supportDir.path);
    PackageInfo.setMockInitialValues(
      appName: 'mucke',
      packageName: 'mucke',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );

    final image = img.Image(width: 2, height: 2);
    image.setPixelRgb(0, 0, 255, 0, 0);
    image.setPixelRgb(1, 0, 255, 0, 0);
    image.setPixelRgb(0, 1, 255, 0, 0);
    image.setPixelRgb(1, 1, 255, 0, 0);
    coverBytes = Uint8List.fromList(img.encodeJpg(image));

    sourceDb = MainDatabase.withQueryExecutor(NativeDatabase.memory());
    destinationDb = MainDatabase.withQueryExecutor(NativeDatabase.memory());
    final getIt = GetIt.instance;
    await getIt.reset();
    getIt.registerSingleton<MainDatabase>(sourceDb);

    sourceRepository = ImportExportRepositoryImpl(
      sourceDb.settingsDao,
      sourceDb.musicDataDao,
      sourceDb.playlistDao,
      _FakeMusicDataRepository(),
    );
    destinationMusicRepository = _FakeMusicDataRepository();
    destinationRepository = ImportExportRepositoryImpl(
      destinationDb.settingsDao,
      destinationDb.musicDataDao,
      destinationDb.playlistDao,
      destinationMusicRepository,
    );
  });

  tearDown(() async {
    await Future<void>.delayed(Duration.zero);
    await sourceDb.close();
    await destinationDb.close();
    await GetIt.instance.reset();
    await tempDir.delete(recursive: true);
  });

  Future<void> insertLibrary(MainDatabase db, int albumId, String? coverPath) async {
    final album = AlbumModel(
      id: albumId,
      title: 'Album',
      artist: 'Artist',
      pubYear: 2024,
      albumArtPath: coverPath,
      color: const Color(0xff112233),
      customCover: coverPath != null,
    );
    await db.musicDataDao.insertAlbums([album]);
    await db.musicDataDao.insertArtists([const ArtistModel(id: 1, name: 'Artist')]);
    await db.musicDataDao.insertSongs([
      SongModel(
        title: 'Song',
        album: album.title,
        albumId: album.id,
        artist: album.artist,
        path: '/music/song.mp3',
        duration: const Duration(minutes: 3),
        blockLevel: 0,
        albumArtPath: coverPath,
        color: album.color,
        discNumber: 1,
        next: false,
        previous: false,
        trackNumber: 1,
        likeCount: 0,
        playCount: 0,
        timeAdded: DateTime.fromMillisecondsSinceEpoch(0),
        lastModified: DateTime.fromMillisecondsSinceEpoch(0),
        year: album.pubYear,
      ),
    ]);
  }

  DataSelection selection({required bool customCovers}) => DataSelection(
        songsAlbumsArtists: true,
        customCovers: customCovers,
        smartlists: false,
        playlists: false,
        libraryFolders: false,
        allowedExtensions: false,
        blockedFiles: false,
        homePageSettings: false,
        generalSettings: false,
      );

  test('keeps legacy JSON export when custom covers are disabled', () async {
    final cover = File('${tempDir.path}/source_cover.jpg')
      ..writeAsBytesSync(coverBytes);
    await insertLibrary(sourceDb, 7, cover.path);

    final path = (await sourceRepository.exportData(
      tempDir.path,
      selection(customCovers: false),
    ))!;

    expect(path, endsWith('.json'));
    final data = json.decode(await File(path).readAsString()) as Map<String, dynamic>;
    final album = (data[ALBUMS] as Map).values.single as Map;
    expect(album, {'title': 'Album', 'artist': 'Artist', 'customCover': true});
  });

  test('uses JSON when the cover option is on but no custom covers exist', () async {
    await insertLibrary(sourceDb, 7, null);

    final path = (await sourceRepository.exportData(
      tempDir.path,
      selection(customCovers: true),
    ))!;

    expect(path, endsWith('.json'));
    final data = json.decode(await File(path).readAsString()) as Map<String, dynamic>;
    final album = (data[ALBUMS] as Map).values.single as Map;
    expect(album['customCover'], isFalse);
    expect(album, isNot(contains('coverFile')));
  });

  test('round-trips and retries a cover with a different local album ID', () async {
    final sourceCover = File('${tempDir.path}/source_cover.jpg')
      ..writeAsBytesSync(coverBytes);
    await insertLibrary(sourceDb, 7, sourceCover.path);

    final path = (await sourceRepository.exportData(
      tempDir.path,
      selection(customCovers: true),
    ))!;
    expect(path, endsWith('.zip'));

    final archive = ZipDecoder().decodeBytes(await File(path).readAsBytes());
    expect(archive.files.map((file) => file.name),
        containsAll(['data.json', 'covers/custom_7.jpg']));
    final data = await destinationRepository.readDataFile(path);
    expect(data, isNotNull);

    await insertLibrary(destinationDb, 42, null);
    destinationMusicRepository.failNextRestore = true;
    await expectLater(
      destinationRepository.importAlbumCovers(),
      throwsA(isA<FormatException>()),
    );
    await destinationRepository.importAlbumCovers();

    final album = (await destinationDb.musicDataDao.getAlbums()).single;
    final song = (await destinationDb.musicDataDao.getSongs()).single;
    expect(album.id, 42);
    expect(album.customCover, isFalse);
    expect(album.albumArtPath, isNull);
    expect(song.albumArtPath, isNull);
    expect(destinationMusicRepository.restored, hasLength(1));
    final (restoredAlbum, restoredPath, restoredColor) =
        destinationMusicRepository.restored.single;
    expect(restoredAlbum.id, 42);
    expect(restoredPath, isNot(sourceCover.path));
    expect(File(restoredPath).readAsBytesSync(), coverBytes);
    expect(restoredColor, 0xff112233);
  });

  test('restoreAlbumCover updates the album and all of its songs', () async {
    await insertLibrary(sourceDb, 7, null);
    final musicRepository = MusicDataRepositoryImpl(
      _FakeLocalMusicFetcher(),
      sourceDb.musicDataDao,
      sourceDb.playlistDao,
    );
    await Future<void>.delayed(Duration.zero);

    final cover = File('${supportDir.path}/covers/imported.jpg');
    await cover.parent.create(recursive: true);
    await cover.writeAsBytes(coverBytes);
    await musicRepository.restoreAlbumCover(
      (await sourceDb.musicDataDao.getAlbums()).single,
      imagePath: cover.path,
      color: 0xff112233,
    );
    await Future<void>.delayed(Duration.zero);

    final album = (await sourceDb.musicDataDao.getAlbums()).single;
    final song = (await sourceDb.musicDataDao.getSongs()).single;
    expect(album.customCover, isTrue);
    expect(album.color?.toARGB32(), 0xff112233);
    expect(File(album.albumArtPath!).readAsBytesSync(), coverBytes);
    expect(song.albumArtPath, album.albumArtPath);
    expect(song.color?.toARGB32(), 0xff112233);
  });

  test('reads legacy JSON without cover data', () async {
    final file = File('${tempDir.path}/legacy.json');
    await file.writeAsString(json.encode({
      APP_VERSION: '1.0.0',
      BUILD_NUMBER: 1,
      DB_VERSION: 22,
      ALBUMS: {
        '7': {'title': 'Album', 'artist': 'Artist'},
      },
    }));

    final data = await destinationRepository.readDataFile(file.path);

    expect(data, isNotNull);
    expect(destinationRepository.getAppData(data!).albums?.length, 1);
    await destinationRepository.importAlbumCovers();
  });

  test('rejects unsafe ZIP entry paths', () async {
    final archive = Archive()
      ..add(ArchiveFile.string('data.json', '{}'))
      ..add(ArchiveFile.bytes('../outside.jpg', [1, 2, 3]));
    final file = File('${tempDir.path}/unsafe.zip')
      ..writeAsBytesSync(ZipEncoder().encodeBytes(archive));

    await expectLater(
      destinationRepository.readDataFile(file.path),
      throwsA(isA<FormatException>()),
    );
    expect(File('${tempDir.path}/outside.jpg').existsSync(), isFalse);
  });

  test('rejects a ZIP with a missing referenced cover', () async {
    final data = {
      APP_VERSION: '1.0.0',
      BUILD_NUMBER: 1,
      DB_VERSION: 22,
      ALBUMS: {
        '7': {
          'title': 'Album',
          'artist': 'Artist',
          'year': 2024,
          'customCover': true,
          'coverFile': 'covers/custom_7.jpg',
        },
      },
    };
    final archive = Archive()..add(ArchiveFile.string('data.json', json.encode(data)));
    final file = File('${tempDir.path}/missing_cover.zip')
      ..writeAsBytesSync(ZipEncoder().encodeBytes(archive));

    await expectLater(
      destinationRepository.readDataFile(file.path),
      throwsA(isA<FormatException>()),
    );
  });

  test('disabling songs and albums also disables custom covers', () {
    final dataSelection = DataSelection.all();
    dataSelection.songsAlbumsArtists = false;

    expect(dataSelection.customCovers, isFalse);
    expect(dataSelection.copy().customCovers, isFalse);
  });
}
