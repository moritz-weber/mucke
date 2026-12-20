import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:async_task/async_task.dart';
import 'package:collection/collection.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show compute, visibleForTesting;
import 'package:flutter/material.dart';
import 'package:haudiotagger/haudiotagger.dart';
import 'package:image/image.dart' as img;
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:rxdart/rxdart.dart';

import '../../domain/entities/scan_failure.dart';
import '../models/album_model.dart';
import '../models/artist_model.dart';
import '../models/default_values.dart';
import '../models/song_model.dart';
import '../models/synced_lyrics_model.dart';
import '../utils.dart';
import 'artist_cover_finder.dart';
import 'library_scan_result.dart';
import 'local_music_fetcher.dart';
import 'music_data_source_contract.dart';
import 'settings_data_source.dart';

const IMAGE_EXTENSIONS = ['.jpg', '.jpeg', '.png'];

class LocalMusicFetcherImpl implements LocalMusicFetcher {
  LocalMusicFetcherImpl(
    this._settingsDataSource,
    this._musicDataSource,
  );

  static final _log = Logger('LocalMusicFetcher');

  final SettingsDataSource _settingsDataSource;
  final MusicDataSource _musicDataSource;

  @override
  ValueStream<int?> get fileNumStream => _fileNumSubject.stream;
  @override
  ValueStream<int?> get progressStream => _progressSubject.stream;

  final BehaviorSubject<int?> _fileNumSubject = BehaviorSubject<int?>();
  final BehaviorSubject<int?> _progressSubject = BehaviorSubject<int?>();

  @override
  Future<LibraryScanResult> getLocalMusic({bool force = false}) async {
    // FIXME: it seems that songs currently loaded in queue are not updated
    _fileNumSubject.add(null);
    _progressSubject.add(null);
    int scanCount = 0;

    final musicDirectories = await _settingsDataSource.libraryFoldersStream.first;
    final libDirs = musicDirectories.map((e) => Directory(e));

    final extString = await _settingsDataSource.fileExtensionsStream.first;
    final allowedExtensions = getExtensionSet(extString);
    final blockedPaths = await _musicDataSource.blockedFilesStream.first;

    final scanPermission = (await DeviceInfoPlugin().androidInfo).version.sdkInt < 33
        ? Permission.storage
        : Permission.audio;
    if (!await scanPermission.isGranted) {
      await scanPermission.request();
      if (!await scanPermission.isGranted) {
        return const LibraryScanResult(
          failures: [ScanFailure(type: ScanFailureType.permission)],
        );
      }
    }

    final Set<String> songFilePaths = {};
    for (final libDir in libDirs) {
      _log.fine('Checking folder: ${libDir.path}');
      songFilePaths.addAll(
        await getSongFilesInDirectory(libDir.path, allowedExtensions, blockedPaths),
      );
    }
    final List<File> songFiles = songFilePaths.map((e) => File(e)).toList();

    _log.fine('Found songs: ${songFiles.length}');

    final albumsInDb = await getSortedAlbums();
    int newAlbumId = albumsInDb.isNotEmpty ? albumsInDb.last.id + 1 : 0;
    _log.fine('New albums start with id: $newAlbumId');

    final artistsInDb = await getSortedArtists();
    int newArtistId = artistsInDb.isNotEmpty ? artistsInDb.last.id + 1 : 0;
    _log.fine('New artists start with id: $newArtistId');

    final List<File> songFilesToCheck = await getSongFilesToCheck(songFiles, force);
    _fileNumSubject.add(songFilesToCheck.length);
    _log.fine('Song files to check: ${songFilesToCheck.length}');

    final existingSongFiles =
        songFiles.where((element) => !songFilesToCheck.contains(element)).toList();
    _log.fine('Existing songs: ${existingSongFiles.length}');

    final structs = await mapSongsAlreadyScanned(existingSongFiles, albumsInDb, artistsInDb);

    final songs = structs['songs'] as List<SongModel>;
    final albums = structs['albums'] as List<AlbumModel>;
    final artists = structs['artists'] as Set<ArtistModel>;
    final albumIdMap = structs['albumIdMap'] as Map<String, int>;
    final albumArtMap = structs['albumArtMap'] as Map<int, String>;

    final scans = await getMetadataForFiles(songFilesToCheck);
    final songsToCheck = scans.metadata;
    final failures = scans.failures;
    _log.fine('Songs to process: ${songsToCheck.length}');

    for (final (songFile, songData, syncedLyrics) in songsToCheck) {
      _log.info('Processing Song ${songFile.path}');
      _progressSubject.add(++scanCount);

      final lastModified = songFile.lastModifiedSync();

      final albumArtist = songData.albumArtist ?? songData.trackArtist;
      final albumString = '${songData.album}___${albumArtist}__${songData.year}';

      if (albumIdMap.containsKey(albumString)) {
        final albumId = albumIdMap[albumString]!;
        // TODO: Potential improvement. If albumArtMap does not contain an entry for this album yet
        // we could test if the current song has a picture. The way it is now if the first SongFile in an album
        // scanned has no picture, the whole album has no Picture.

        songs.add(
          SongModel.fromMetadata(
            path: songFile.path,
            songData: songData,
            albumId: albumId,
            albumArtPath: albumArtMap[albumId],
            lastModified: lastModified,
            syncedLyrics: syncedLyrics,
          ),
        );
        continue;
      }

      final albumId = await getAlbumId(
        newAlbumId,
        songData.album,
        albumArtist,
        songData.year,
      );
      albumIdMap[albumString] = albumId;
      newAlbumId = max(newAlbumId, albumId + 1);

      // A user-provided cover must survive rescans: keep the existing cover and
      // accent color instead of extracting art from the files again.
      final customCoverAlbum =
          albumsInDb.firstWhereOrNull((a) => a.id == albumId && a.customCover);
      if (customCoverAlbum != null && customCoverAlbum.albumArtPath != null) {
        albumArtMap[albumId] = customCoverAlbum.albumArtPath!;

        final String? songArtist = songData.trackArtist;
        final artistName = albumArtist ?? (songArtist ?? DEF_ARTIST);
        final artist = artistsInDb.firstWhereOrNull((a) => a.name == artistName);
        if (artist != null) artists.add(artist);
        if (artists.none((a) => a.name == artistName)) {
          artists.add(ArtistModel(name: artistName, id: newArtistId++));
        }

        albums.add(customCoverAlbum);
        songs.add(
          SongModel.fromMetadata(
            path: songFile.path,
            songData: songData,
            albumId: albumId,
            lastModified: lastModified,
            albumArtPath: customCoverAlbum.albumArtPath,
            color: customCoverAlbum.color,
            syncedLyrics: syncedLyrics,
          ),
        );
        continue;
      }

      Uint8List? albumArt = songData.pictures.firstOrNull?.bytes;

      // fallback to get albumArt
      if (albumArt == null) {
        // get directory of song and look for image files
        final images = await songFile.parent
            .list(recursive: false, followLinks: false)
            .where((item) =>
                FileSystemEntity.isFileSync(item.path) &&
                IMAGE_EXTENSIONS.contains(p.extension(item.path).toLowerCase()))
            .asyncMap((item) => File(item.path))
            .toList();
        for (final image in images) {
          try {
            albumArt = image.readAsBytesSync();
            break;
          } catch (e) {
            _log.severe('Could not read image file: ${image.path}');
            failures.add(
              ScanFailure(
                path: image.path,
                type: ScanFailureType.albumArt,
                reason: e.toString(),
              ),
            );
          }
        }
      }

      if (albumArt != null) {
        albumArtMap[albumId] = await cacheAlbumArt(albumArt, albumId);
      }

      final String? songArtist = songData.trackArtist;
      final String artistName = albumArtist ?? (songArtist ?? DEF_ARTIST);

      final artist = artistsInDb.firstWhereOrNull((a) => a.name == artistName);
      if (artist != null) artists.add(artist);
      if (artists.none((a) => a.name == artistName)) {
        // artist is also not in the set already
        artists.add(ArtistModel(name: artistName, id: newArtistId++));
      }

      albums.add(
        AlbumModel.fromMetadata(
          songData: songData,
          albumId: albumId,
          albumArtPath: albumArtMap[albumId],
        ),
      );
      songs.add(
        SongModel.fromMetadata(
          path: songFile.path,
          songData: songData,
          albumId: albumId,
          lastModified: lastModified,
          albumArtPath: albumArtMap[albumId],
          syncedLyrics: syncedLyrics,
        ),
      );
    }

    _log.fine('Songs in list: ${songs.length}');

    final albumAccentTasks = albums
        .where((element) => element.color == null && element.albumArtPath != null)
        .map((e) => AccentGenerator(e.id, File(e.albumArtPath!)));

    final asyncExecutor = AsyncExecutor(
      sequential: false,
      parallelism: max(Platform.numberOfProcessors - 1, 1),
      taskTypeRegister: accentGeneratorTypeRegister,
    );

    asyncExecutor.logger.enabled = true;

    final executions = asyncExecutor.executeAll(albumAccentTasks);

    _fileNumSubject.add(executions.length);
    scanCount = 0;

    final albumColorMap = <int, Color>{};
    final albumTitleById = {for (final a in albums) a.id: a.title};

    for (final execution in executions) {
      _progressSubject.add(++scanCount);
      final (albumId, albumArtPath, color) = await execution;
      if (color == null) {
        _log.warning('failed getting color for albumId $albumId');
        failures.add(
          ScanFailure(
            path: albumTitleById[albumId],
            type: ScanFailureType.accentColor,
          ),
        );
        continue;
      }

      albumColorMap[albumId] = color;
    }

    asyncExecutor.close();

    for (int i = 0; i < albums.length; i++) {
      final Color? color = albumColorMap[albums[i].id];
      if (color != null) albums[i] = albums[i].copyWith(color: color);
    }

    for (int i = 0; i < songs.length; i++) {
      final Color? color = albumColorMap[songs[i].albumId];
      if (color != null) songs[i] = songs[i].copyWith(color: color);
    }

    final updatedArtists = await updateArtistCovers(
      artists.toList(),
      albums,
      songs,
      artistsInDb,
      musicDirectories.toList(),
    );

    return LibraryScanResult(
      songs: songs,
      albums: albums,
      artists: updatedArtists,
      failures: failures,
    );
  }

  Future<Set<String>> getSongFilesInDirectory(
      String path, Set<String> allowedExtensions, Set<String> blockedPaths) async {
    return Directory(path)
        .list(recursive: true, followLinks: false)
        .where((item) => FileSystemEntity.isFileSync(item.path))
        .where((item) => !blockedPaths.contains(item.path))
        .where((item) {
          try {
            final extension = p.extension(item.path).toLowerCase().substring(1);
            return allowedExtensions.contains(extension);
          } on RangeError {
            return false;
          }
        })
        .asyncMap((item) => item.path)
        .toSet();
  }

  /// Returns a list of all new song files and files that have changed since they where last imported.
  /// If [force] is true, all [songFiles] are returned so every file is rescanned.
  Future<List<File>> getSongFilesToCheck(List<File> songFiles, [bool force = false]) async {
    if (force) return songFiles;

    final List<File> songFilesToCheck = [];
    final songsInDb = Map<String, SongModel>.fromIterable(
      await _musicDataSource.songStream.first,
      key: (s) => (s as SongModel).path,
    );

    for (final songFile in songFiles) {
      final lastModified = songFile.lastModifiedSync();
      final song = songsInDb[songFile.path];

      if (song == null || lastModified.isAfter(song.lastModified)) songFilesToCheck.add(songFile);
    }

    return songFilesToCheck;
  }

  Future<List<ArtistModel>> getSortedArtists() async {
    return (await _musicDataSource.artistStream.first)..sort((a, b) => a.id.compareTo(b.id));
  }

  Future<List<AlbumModel>> getSortedAlbums() async {
    return (await _musicDataSource.albumStream.first)..sort((a, b) => a.id.compareTo(b.id));
  }

  Future<int> getAlbumId(int newAlbumId, String? album, String? albumArtist, int? year) async {
    return await _musicDataSource.getAlbumId(album, albumArtist, year) ?? newAlbumId++;
  }

  Future<String> cacheAlbumArt(Uint8List albumArt, int albumId) async {
    final Directory dir = await getApplicationSupportDirectory();
    final albumArtPath = '${dir.path}/$albumId';
    final file = File(albumArtPath);
    file.writeAsBytesSync(albumArt);

    return albumArtPath;
  }

  Future<String> cacheArtistArt(Uint8List artistArt, int artistId) async {
    final Directory dir = await getApplicationSupportDirectory();
    final artistArtDir = Directory(p.join(dir.path, 'artist_covers'))
      ..createSync(recursive: true);
    final artistArtPath = p.join(artistArtDir.path, artistId.toString());
    File(artistArtPath).writeAsBytesSync(artistArt);

    return artistArtPath;
  }

  Future<void> _clearCachedArtistCover(int artistId) async {
    final Directory dir = await getApplicationSupportDirectory();
    final cachedCover = File(p.join(dir.path, 'artist_covers', artistId.toString()));
    if (cachedCover.existsSync()) cachedCover.deleteSync();
  }

  @visibleForTesting
  Future<List<ArtistModel>> updateArtistCovers(
    List<ArtistModel> artists,
    List<AlbumModel> albums,
    List<SongModel> songs,
    List<ArtistModel> artistsInDb,
    List<String> libraryFolders,
  ) async {
    final albumArtistById = {for (final album in albums) album.id: album.artist};
    final songPathsByArtist = <String, List<String>>{};
    for (final song in songs) {
      final albumArtist = albumArtistById[song.albumId];
      if (albumArtist == null) continue;
      songPathsByArtist.putIfAbsent(albumArtist, () => []).add(song.path);
    }

    final artistsByName = {for (final artist in artistsInDb) artist.name: artist};
    final coverFinder = ArtistCoverFinder();
    final updatedArtists = <ArtistModel>[];
    for (final artist in artists) {
      final existingArtist = artistsByName[artist.name];
      if (existingArtist != null && existingArtist.customCover) {
        updatedArtists.add(existingArtist);
        continue;
      }

      if (existingArtist != null &&
          !existingArtist.customCover &&
          existingArtist.coverPath != null) {
        await _clearCachedArtistCover(existingArtist.id);
      }

      final sourceCoverPath = coverFinder.find(
        songPathsByArtist[artist.name] ?? const [],
        libraryFolders,
      );
      if (sourceCoverPath == null) {
        updatedArtists.add(artist.withCover());
        continue;
      }

      try {
        final imageBytes = await File(sourceCoverPath).readAsBytes();
        final color = await compute(accentColorOfImage, imageBytes);
        if (color == null) {
          throw const FormatException('Could not decode artist cover image');
        }
        final cachedCoverPath = await cacheArtistArt(imageBytes, artist.id);
        updatedArtists.add(
          artist.withCover(
            coverPath: cachedCoverPath,
            color: Color(color),
          ),
        );
      } catch (e) {
        _log.warning('Could not use artist cover for ${artist.name}: $e');
        await _clearCachedArtistCover(artist.id);
        updatedArtists.add(artist.withCover());
      }
    }

    return updatedArtists;
  }

  /// Maps all the songs that where scanned previously, and their Albums and Artists to the new data structures
  Future<Map<String, dynamic>> mapSongsAlreadyScanned(
    List<File> songFiles,
    List<AlbumModel> albumsInDb,
    List<ArtistModel> artistsInDb,
  ) async {
    _log.fine('Mapping already scanned songs: START');
    final List<SongModel> songs = [];
    final List<AlbumModel> albums = [];
    final Set<ArtistModel> artists = {};

    final Map<String, int> albumIdMap = {};
    final Map<int, String> albumArtMap = {};

    /// album id, background color
    final Map<int, Color?> colorMap = {};

    for (final songFile in songFiles) {
      _log.fine('${songFile.path}');
      final song = (await _musicDataSource.getSongByPath(songFile.path))!;

      final album = albumsInDb.singleWhere((a) => a.id == song.albumId);
      final albumString = '${album.title}___${album.artist}__${album.pubYear}';

      if (albumIdMap.containsKey(albumString)) {
        // we already encountered the album (at least by albumString)
        // make sure the id is consistent
        if (album.id != albumIdMap[albumString])
          songs.add(
            song.copyWith(
              albumId: albumIdMap[albumString],
              color: colorMap[albumIdMap[albumString]],
            ),
          );
        else
          songs.add(song.copyWith(color: colorMap[album.id]));
      } else {
        albumIdMap[albumString] = album.id;

        if (album.albumArtPath != null) {
          albumArtMap[album.id] = album.albumArtPath!;
          if (album.color != null) colorMap[album.id] = album.color;
        }
        albums.add(album);
        final artist = artistsInDb.singleWhere((a) => a.name == album.artist);
        artists.add(artist);

        songs.add(song.copyWith(color: colorMap[album.id]));
      }
    }
    _log.fine('Mapping already scanned songs: DONE');
    return {
      'songs': songs,
      'albums': albums,
      'artists': artists,
      'albumIdMap': albumIdMap,
      'albumArtMap': albumArtMap
    };
  }

  Future<MetadataScanResult> getMetadataForFiles(List<File> filesToCheck) async {
    _log.fine('Getting meta data for songs: START');
    final List<(File, Tag, SyncedLyricsModel?)> songsMetadata = [];
    final List<ScanFailure> failures = [];

    final tasks = filesToCheck.map((e) => MetadataLoader(e));

    final asyncExecutor = AsyncExecutor(
      sequential: false,
      parallelism: max(Platform.numberOfProcessors - 1, 1),
      taskTypeRegister: metadataLoaderTypeRegister,
    );

    asyncExecutor.logger.enabled = true;

    final executions = asyncExecutor.executeAll(tasks);

    await Future.wait(executions);

    for (final execution in executions) {
      final (file, tag, syncedLyrics, error) = await execution;
      if (tag != null) {
        songsMetadata.add((file, tag, syncedLyrics));
      } else {
        failures.add(
          ScanFailure(
            path: file.path,
            type: ScanFailureType.metadataRead,
            reason: error,
          ),
        );
      }
    }

    asyncExecutor.close();

    _log.fine('Getting meta data for songs: DONE');
    return MetadataScanResult(metadata: songsMetadata, failures: failures);
  }

  Set<String> getExtensionSet(String extString) {
    List<String> extensions = extString.toLowerCase().split(',');
    extensions = extensions.map((e) => e.trim()).toList();
    extensions = extensions.whereNot((element) => element.isEmpty).toList();
    return Set<String>.from(extensions);
  }

  Future<List<File>> getAllFilesRecursively(String path) async {
    final List<File> files = [];
    if (FileSystemEntity.isDirectorySync(path)) {
      final dir = Directory(path);
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        files.addAll(await getAllFilesRecursively(entity.path));
      }
    } else if (FileSystemEntity.isFileSync(path)) {
      files.add(File(path));
    }
    return files;
  }
}

/// The parsed metadata for a batch of files, plus any that failed to read.
class MetadataScanResult {
  const MetadataScanResult({
    required this.metadata,
    required this.failures,
  });

  final List<(File, Tag, SyncedLyricsModel?)> metadata;
  final List<ScanFailure> failures;
}

List<AsyncTask> metadataLoaderTypeRegister() => [MetadataLoader(File(''))];

class MetadataLoader extends AsyncTask<File, (File, Tag?, SyncedLyricsModel?, String?)> {
  MetadataLoader(this.file);

  final File file;

  @override
  AsyncTask<File, (File, Tag?, SyncedLyricsModel?, String?)> instantiate(
    File parameters, [
    Map<String, SharedData>? sharedData,
  ]) {
    return MetadataLoader(parameters);
  }

  @override
  File parameters() {
    return file;
  }

  @override
  FutureOr<(File, Tag?, SyncedLyricsModel?, String?)> run() async {
    try {
      var tag = await Haudiotagger.read(file.path);

      if (tag == null) {
        return (file, null, null, null);
      }

      final stem = p.basenameWithoutExtension(file.path);
      final lrcFiles = await file.parent
          .list(recursive: false, followLinks: false)
          .where((item) =>
              FileSystemEntity.isFileSync(item.path) &&
              p.basenameWithoutExtension(item.path).toLowerCase() == stem.toLowerCase() &&
              p.extension(item.path).toLowerCase() == '.lrc')
          .toList();
      if (lrcFiles.isNotEmpty) {
        final lyrics = File(lrcFiles.first.path).readAsStringSync();
        if (lyrics.isNotEmpty) {
          tag = tag.copyWith(lyrics: lyrics);
        }
      }

      // Parse synced lyrics from the (possibly lrc-overridden) lyrics text.
      final SyncedLyricsModel? syncedLyrics =
          tag.lyrics != null ? SyncedLyricsModel.fromLrc(tag.lyrics!) : null;

      return (file, tag, syncedLyrics, null);
    } catch (e) {
      return (file, null, null, e.toString());
    }
  }
}

List<AsyncTask> accentGeneratorTypeRegister() => [AccentGenerator(0, File(''))];

class AccentGenerator extends AsyncTask<(int, File), (int, String, Color?)> {
  AccentGenerator(this.albumId, this.pictureFile);

  final File pictureFile;
  final int albumId;

  @override
  AsyncTask<(int, File), (int, String, Color?)> instantiate((int, File) parameters,
      [Map<String, SharedData>? sharedData]) {
    return AccentGenerator(parameters.$1, parameters.$2);
  }

  @override
  (int, File) parameters() {
    return (albumId, pictureFile);
  }

  @override
  FutureOr<(int, String, Color?)> run() async {
    final image = await _loadImage(pictureFile);
    if (image == null) return (albumId, pictureFile.path, null);
    return (albumId, pictureFile.path, getBackgroundColor(image));
  }

  Future<img.Image?> _loadImage(File file) async {
    final data = await file.readAsBytes();
    img.Image? image;
    try {
      image = img.decodeImage(data);
    } catch (e) {
      return null;
    }

    return image;
  }
}
