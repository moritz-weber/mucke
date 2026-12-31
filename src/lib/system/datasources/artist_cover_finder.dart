import 'dart:io';

import 'package:path/path.dart' as p;

import '../../defaults.dart';

const artistCoverExtensions = ['jpg', 'jpeg', 'png', 'webp'];

String? findArtistCoverImage(
  List<String> songPaths,
  List<String> libraryFolders, [
  String fileStems = ARTIST_COVER_FILE_STEMS,
]) =>
    ArtistCoverFinder(fileStems: fileStems).find(songPaths, libraryFolders);

List<String> parseArtistCoverFileStems(String? fileStems) {
  final stems = fileStems
      ?.split(',')
      .map((stem) => stem.trim())
      .where((stem) => stem.isNotEmpty)
      .toSet()
      .toList();
  return stems == null || stems.isEmpty ? [ARTIST_COVER_FILE_STEMS] : stems;
}

/// The idea behind the artist cover finder: For each song, we search its parent paths
/// for a file that matches one of the specified artist cover file stems and extensions.
/// This is done for all songs that belong to the same artist to determine the appropriate image.
class ArtistCoverFinder {
  ArtistCoverFinder({String fileStems = ARTIST_COVER_FILE_STEMS})
      : _fileStems = parseArtistCoverFileStems(fileStems)
            .map((stem) => stem.toLowerCase())
            .toSet();

  final Set<String> _fileStems;
  final _directoryCache = <(String, String), String?>{};

  /// For a given list of [songPaths] (that should belong to the same artist),
  /// find the artist image that has the most songs in the file tree below it.
  String? find(List<String> songPaths, List<String> libraryFolders) {
    final matches = <String, int>{};

    for (final songPath in songPaths) {
      final libraryFolder = _containingLibraryFolder(songPath, libraryFolders);
      if (libraryFolder == null) continue;

      final directory = p.dirname(p.normalize(p.absolute(songPath)));
      final coverPath = _findCoverInParents(
        directory,
        libraryFolder,
        _fileStems,
        _directoryCache,
      );
      if (coverPath != null) {
        matches[coverPath] = (matches[coverPath] ?? 0) + 1;
      }
    }

    final rankedMatches = matches.entries.toList()
      ..sort((a, b) {
        final countComparison = b.value.compareTo(a.value);
        return countComparison != 0 ? countComparison : a.key.compareTo(b.key);
      });

    return rankedMatches.isEmpty ? null : rankedMatches.first.key;
  }
}

String? _containingLibraryFolder(String songPath, List<String> libraryFolders) {
  final absoluteSongPath = p.normalize(p.absolute(songPath));
  final matches = libraryFolders.where((folder) {
    final absoluteFolder = p.normalize(p.absolute(folder));
    return p.equals(absoluteFolder, p.dirname(absoluteSongPath)) ||
        p.isWithin(absoluteFolder, absoluteSongPath);
  }).toList();
  if (matches.isEmpty) return null;

  matches.sort((a, b) => p
      .normalize(p.absolute(b))
      .length
      .compareTo(p.normalize(p.absolute(a)).length));
  return p.normalize(p.absolute(matches.first));
}

String? _findCoverInParents(
  String directory,
  String libraryFolder,
  Set<String> fileStems,
  Map<(String, String), String?> cache,
) {
  final cacheKey = (directory, libraryFolder);
  if (cache.containsKey(cacheKey)) return cache[cacheKey];

  final normalizedLibraryFolder = p.normalize(libraryFolder);
  final normalizedDirectory = p.normalize(directory);
  if (!p.equals(normalizedDirectory, normalizedLibraryFolder) &&
      !p.isWithin(normalizedLibraryFolder, normalizedDirectory)) {
    return null;
  }

  final candidates = Directory(directory)
      .listSync(recursive: false, followLinks: false)
      .whereType<File>()
      .where((file) {
    final basename = p.basename(file.path).toLowerCase();
    final extension = p.extension(basename);
    return extension.isNotEmpty &&
        artistCoverExtensions.contains(extension.substring(1)) &&
        fileStems.contains(p.basenameWithoutExtension(basename));
  }).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final result = candidates.isEmpty ? null : candidates.first.path;

  cache[cacheKey] = result;
  if (result != null ||
      p.equals(normalizedDirectory, normalizedLibraryFolder)) {
    return result;
  }

  final parent = p.dirname(directory);
  if (parent == directory) return null;

  final parentResult =
      _findCoverInParents(parent, libraryFolder, fileStems, cache);
  cache[cacheKey] = parentResult;
  return parentResult;
}
