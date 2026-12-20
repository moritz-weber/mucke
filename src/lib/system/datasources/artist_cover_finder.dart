import 'dart:io';

import 'package:path/path.dart' as p;

const artistCoverFilenames = ['artist.jpg', 'artist.jpeg', 'artist.png', 'artist.webp'];

String? findArtistCoverImage(
  List<String> songPaths,
  List<String> libraryFolders,
) =>
    ArtistCoverFinder().find(songPaths, libraryFolders);

class ArtistCoverFinder {
  final _directoryCache = <(String, String), String?>{};

  String? find(List<String> songPaths, List<String> libraryFolders) {
    final matches = <String, int>{};

    for (final songPath in songPaths) {
      final libraryFolder = _containingLibraryFolder(songPath, libraryFolders);
      if (libraryFolder == null) continue;

      final directory = p.dirname(p.normalize(p.absolute(songPath)));
      final coverPath =
          _findCoverInParents(directory, libraryFolder, _directoryCache);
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
      .where((file) =>
          artistCoverFilenames.contains(p.basename(file.path).toLowerCase()))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final result = candidates.isEmpty ? null : candidates.first.path;

  cache[cacheKey] = result;
  if (result != null ||
      p.equals(normalizedDirectory, normalizedLibraryFolder)) {
    return result;
  }

  final parent = p.dirname(directory);
  if (parent == directory) return null;

  final parentResult = _findCoverInParents(parent, libraryFolder, cache);
  cache[cacheKey] = parentResult;
  return parentResult;
}
