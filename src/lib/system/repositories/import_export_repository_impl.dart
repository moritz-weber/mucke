import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../constants.dart';
import '../../domain/entities/app_data.dart';
import '../../domain/repositories/import_export_repository.dart';
import '../../domain/repositories/music_data_repository.dart';
import '../datasources/drift_database.dart';
import '../datasources/music_data_source_contract.dart';
import '../datasources/playlist_data_source.dart';
import '../datasources/settings_data_source.dart';
import '../models/app_data_model.dart';

class ImportExportRepositoryImpl implements ImportExportRepository {
  ImportExportRepositoryImpl(
    this._settingsDataSource,
    this._musicDataSource,
    this._playlistDataSource,
    this._musicDataRepository,
  );

  final SettingsDataSource _settingsDataSource;
  final MusicDataSource _musicDataSource;
  final PlaylistDataSource _playlistDataSource;
  final MusicDataRepository _musicDataRepository;

  Archive? _importArchive;
  Map<String, dynamic>? _importData;

  @override
  Future<Map<String, dynamic>?> readDataFile(String inputPath) async {
    final bytes = await File(inputPath).readAsBytes();
    _importArchive = null;
    _importData = null;

    final Map<String, dynamic> data;
    if (_isZip(bytes)) {
      final archive = _decodeArchive(bytes);
      _validateArchivePaths(archive);
      final dataFiles =
          archive.files.where((file) => file.isFile && _archivePath(file) == 'data.json').toList();
      if (dataFiles.length != 1) {
        throw const FormatException('ZIP must contain exactly one data.json file');
      }
      data = _decodeData(dataFiles.single.content);
      _validateCoverReferences(data, archive);
      _importArchive = archive;
    } else {
      data = _decodeData(bytes);
      if (_coverReferences(data).isNotEmpty) {
        throw const FormatException('Cover references require a ZIP export');
      }
    }

    _importData = data;
    return data;
  }

  // @override
  // Future<bool> importData(AppData data, DataSelection selection) async {
  //   if (selection.generalSettings && data.generalSettings != null) {
  //     final settings = data.generalSettings!;
  //     await _loadSettings(settings.map((key, value) => MapEntry(key, value as String)));
  //   }
  //   return true;
  // }

  @override
  Future<String?> exportData(String outputPath, DataSelection selection) async {
    final packageInfo = await PackageInfo.fromPlatform();

    final version = packageInfo.version;
    final buildNumber = packageInfo.buildNumber;

    final db = GetIt.I<MainDatabase>();

    // TODO: maybe move this to AppDataModel
    final Map<String, dynamic> data = {
      APP_VERSION: version,
      BUILD_NUMBER: buildNumber,
      DB_VERSION: db.schemaVersion,
    };

    final coverFiles = <ArchiveFile>[];
    final kvSettings = await _settingsDataSource.getKeyValueSettings();

    if (selection.allowedExtensions) {
      // we take this constant directly from the database constants
      data[SETTING_ALLOWED_EXTENSIONS] = kvSettings[SETTING_ALLOWED_EXTENSIONS];
    }
    if (selection.blockedFiles) {
      data[BLOCKED_FILES] = await _musicDataSource.getBlockedFiles();
    }
    if (selection.libraryFolders) {
      data[LIBRARY_FOLDERS] = await _settingsDataSource.getLibraryFolders();
    }
    // if (selection.generalSettings) {
    //   kvSettings.remove(SETTING_ALLOWED_EXTENSIONS);
    //   data[SETTINGS] = kvSettings;
    // }
    if (selection.songsAlbumsArtists) {
      final songs = await _musicDataSource.getSongs();
      data[SONGS] = <String, Map>{for (final song in songs) song.path: song.toExportMap()};

      final albums = await _musicDataSource.getAlbums();
      final albumExports = <String, Map>{};
      data[ALBUMS] = albumExports;
      for (final album in albums) {
        String? coverFile;
        if (selection.customCovers && album.customCover && album.albumArtPath != null) {
          coverFile = 'covers/custom_${album.id}.jpg';
          final bytes = await File(album.albumArtPath!).readAsBytes();
          coverFiles.add(ArchiveFile.noCompress(coverFile, bytes.length, bytes));
        }
        albumExports[album.id.toString()] = album.toExportMap(coverFile: coverFile);
      }

      final artists = await _musicDataSource.getArtists();
      final artistExports = <String, Map>{};
      data[ARTISTS] = artistExports;
      for (final artist in artists) {
        String? coverFile;
        if (selection.customCovers && artist.customCover && artist.coverPath != null) {
          coverFile = 'covers/custom_artist_${artist.id}.jpg';
          final bytes = await File(artist.coverPath!).readAsBytes();
          coverFiles.add(ArchiveFile.noCompress(coverFile, bytes.length, bytes));
        }
        artistExports[artist.id.toString()] = artist.toExportMap(coverFile: coverFile);
      }
    }
    if (selection.smartlists) {
      final smartlists = await _playlistDataSource.getSmartlists();
      data[SMARTLISTS] = [for (final sl in smartlists) sl.toExportMap()];
    }
    if (selection.playlists) {
      final playlists = await _playlistDataSource.getPlaylists();
      final playlistsExport = <Map<String, dynamic>>[];
      for (final playlist in playlists) {
        final songs = await _playlistDataSource.getPlaylistSongs(playlist);
        final plExport = playlist.toExportMap();
        plExport['SONGS'] = songs.map((e) => e.path).toList();
        playlistsExport.add(plExport);
      }
      data[PLAYLISTS] = playlistsExport;
    }

    final dataJSON = json.encode(data);

    if (coverFiles.isEmpty) {
      final file = File('$outputPath/${_fileName()}');
      await file.writeAsString(dataJSON);
      return file.path;
    }

    final archive = Archive()..add(ArchiveFile.string('data.json', dataJSON));
    coverFiles.forEach(archive.add);
    final file = File('$outputPath/${_fileName('zip')}');
    await file.writeAsBytes(ZipEncoder().encodeBytes(archive));
    return file.path;
  }

  @override
  AppData getAppData(Map<String, dynamic> data) {
    return AppDataModel.fromMap(data);
  }

  // Future<void> _loadSettings(Map<String, String> settings) async {
  //   await _settingsDataSource.loadKeyValueSettings(settings);
  // }

  @override
  Future<void> importPlaylist(Map<String, dynamic> playlistData, Map<String, Map> songData) async {
    return await _playlistDataSource.importPlaylist(playlistData, songData);
  }

  @override
  Future<void> importSmartlist(
      Map<String, dynamic> smartlistData, Map<String, Map> artistData) async {
    return await _playlistDataSource.importSmartlist(smartlistData, artistData);
  }

  @override
  Future<void> importSongMetadata(Map<String, Map> data) async {
    return await _musicDataSource.importSongMetadata(data);
  }

  @override
  Future<void> importCustomCovers() async {
    final data = _importData;
    final archive = _importArchive;
    if (data == null) return;

    final coverAlbums = _coverAlbums(data);
    final coverArtists = _coverArtists(data);
    if (coverAlbums.isEmpty && coverArtists.isEmpty) {
      _importArchive = null;
      _importData = null;
      return;
    }
    if (archive == null) {
      throw const FormatException('Cover references require a ZIP export');
    }

    final localAlbums = await _musicDataSource.getAlbums();
    for (final exported in coverAlbums) {
      final matches = localAlbums.where((album) =>
          album.title == exported['title'] &&
          album.artist == exported['artist'] &&
          album.pubYear == exported['year']);
      if (matches.isEmpty) continue;
      if (matches.length != 1) {
        throw const FormatException('Album cover reference is ambiguous');
      }

      final localAlbum = matches.single;
      await _restoreCover(
        archive: archive,
        coverFile: exported['coverFile'] as String,
        fileName: 'custom_${localAlbum.id}',
        restore: (imagePath) => _musicDataRepository.restoreAlbumCover(
          localAlbum,
          imagePath: imagePath,
          color: exported['color'] as int?,
        ),
      );
    }

    final localArtists = await _musicDataSource.getArtists();
    for (final exported in coverArtists) {
      final matches = localArtists.where((artist) => artist.name == exported['name']);
      if (matches.isEmpty) continue;
      if (matches.length != 1) {
        throw const FormatException('Artist cover reference is ambiguous');
      }

      final localArtist = matches.single;
      await _restoreCover(
        archive: archive,
        coverFile: exported['coverFile'] as String,
        fileName: 'custom_artist_${localArtist.id}',
        restore: (imagePath) => _musicDataRepository.restoreArtistCover(
          localArtist,
          imagePath: imagePath,
          color: exported['color'] as int?,
        ),
      );
    }

    _importArchive = null;
    _importData = null;
  }

  Future<void> _restoreCover({
    required Archive archive,
    required String coverFile,
    required String fileName,
    required Future<void> Function(String imagePath) restore,
  }) async {
    final bytes = _coverBytes(archive, coverFile);
    final supportDir = await getApplicationSupportDirectory();
    final coversDir = Directory('${supportDir.path}/covers');
    await coversDir.create(recursive: true);
    final cover = File(
      '${coversDir.path}/${fileName}_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await cover.writeAsBytes(bytes);
    try {
      await restore(cover.path);
    } catch (_) {
      await cover.delete();
      rethrow;
    }
  }
}

bool _isZip(Uint8List bytes) {
  const signatures = [
    [0x50, 0x4b, 0x03, 0x04],
    [0x50, 0x4b, 0x05, 0x06],
    [0x50, 0x4b, 0x07, 0x08],
  ];
  return bytes.length >= 4 &&
      signatures.any((signature) =>
          bytes[0] == signature[0] &&
          bytes[1] == signature[1] &&
          bytes[2] == signature[2] &&
          bytes[3] == signature[3]);
}

Archive _decodeArchive(Uint8List bytes) {
  try {
    return ZipDecoder().decodeBytes(bytes, verify: true);
  } catch (error) {
    throw FormatException('Invalid ZIP export: $error');
  }
}

Map<String, dynamic> _decodeData(Uint8List bytes) {
  try {
    final decoded = json.decode(utf8.decode(bytes));
    if (decoded is! Map) throw const FormatException('Data file must contain an object');
    return Map<String, dynamic>.from(decoded);
  } on FormatException {
    rethrow;
  } catch (error) {
    throw FormatException('Invalid data file: $error');
  }
}

String _archivePath(ArchiveFile file) {
  final name = file.name;
  final parts = name.split('/');
  final pathParts =
      file.isDirectory && name.endsWith('/') ? parts.sublist(0, parts.length - 1) : parts;
  final valid = name.isNotEmpty &&
      !name.startsWith('/') &&
      !name.contains('\\') &&
      !name.contains('\x00') &&
      !RegExp(r'^[A-Za-z]:').hasMatch(name) &&
      !file.isSymbolicLink &&
      !file.isHardLink &&
      pathParts.isNotEmpty &&
      pathParts.every((part) => part.isNotEmpty && part != '.' && part != '..');
  if (!valid) throw FormatException('Unsafe ZIP entry path: $name');
  return name;
}

void _validateArchivePaths(Archive archive) {
  archive.files.forEach(_archivePath);
}

List<Map<String, dynamic>> _coverAlbums(Map<String, dynamic> data) {
  final albums = data[ALBUMS];
  if (albums is! Map) return [];

  final covers = <Map<String, dynamic>>[];
  for (final value in albums.values) {
    if (value is! Map) continue;
    final album = Map<String, dynamic>.from(value);
    if (!album.containsKey('coverFile')) continue;

    final coverFile = album['coverFile'];
    if (album['customCover'] != true ||
        coverFile is! String ||
        album['title'] is! String ||
        album['artist'] is! String ||
        (album['year'] != null && album['year'] is! int) ||
        (album['color'] != null && album['color'] is! int)) {
      throw const FormatException('Invalid album cover metadata');
    }
    covers.add(album);
  }
  return covers;
}

List<Map<String, dynamic>> _coverArtists(Map<String, dynamic> data) {
  final artists = data[ARTISTS];
  if (artists is! Map) return [];

  final covers = <Map<String, dynamic>>[];
  for (final value in artists.values) {
    if (value is! Map) continue;
    final artist = Map<String, dynamic>.from(value);
    if (!artist.containsKey('coverFile')) continue;

    final coverFile = artist['coverFile'];
    if (artist['customCover'] != true ||
        coverFile is! String ||
        artist['name'] is! String ||
        (artist['color'] != null && artist['color'] is! int)) {
      throw const FormatException('Invalid artist cover metadata');
    }
    covers.add(artist);
  }
  return covers;
}

Set<String> _coverReferences(Map<String, dynamic> data) => {
      ..._coverAlbums(data).map((album) => album['coverFile'] as String),
      ..._coverArtists(data).map((artist) => artist['coverFile'] as String),
    };

Uint8List _coverBytes(Archive archive, String reference) {
  final matches =
      archive.files.where((file) => file.isFile && _archivePath(file) == reference).toList();
  if (matches.length != 1) throw FormatException('Missing cover file: $reference');
  return matches.single.content;
}

void _validateCoverReferences(Map<String, dynamic> data, Archive archive) {
  final references = _coverReferences(data);
  const coverPattern = r'^covers/custom_(?:artist_)?[0-9]+\.jpg$';
  for (final reference in references) {
    if (!RegExp(coverPattern).hasMatch(reference)) {
      throw FormatException('Invalid cover file reference: $reference');
    }
    _coverBytes(archive, reference);
  }
}

String _fileName([String extension = 'json']) {
  final now = DateTime.now();
  final DateFormat formatter = DateFormat('yyyy-MM-dd_HH-mm-ss');
  final String formatted = formatter.format(now);

  return 'mucke_$formatted.$extension';
}
