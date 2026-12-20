import 'dart:ui';

import '../models/album_model.dart';
import '../models/artist_model.dart';
import '../models/song_model.dart';

abstract class MusicDataSource {
  Stream<List<SongModel>> get songStream;
  Stream<List<SongModel>> getAlbumSongStream(AlbumModel album);
  Stream<List<SongModel>> getArtistSongStream(ArtistModel artist);
  Stream<SongModel> getSongStream(String path);
  Future<SongModel?> getSongByPath(String path);
  Future<SongModel?> getPredecessor(SongModel song);
  Future<SongModel?> getSuccessor(SongModel song);
  Future<List<SongModel>> getSongsFromSameAlbum(SongModel song);

  Stream<List<AlbumModel>> get albumStream;
  Stream<List<AlbumModel>> getArtistAlbumStream(ArtistModel artist);

  Stream<List<ArtistModel>> get artistStream;

  Future<void> updateSongs(List<SongModel> songModels);

  /// Inserts scanned songs and returns the paths of songs that were in the
  /// database but are not part of [songModels] (i.e. their files are gone).
  /// Those rows are deleted by this call.
  Future<List<String>> insertSongs(List<SongModel> songModels);

  Future<void> insertAlbums(List<AlbumModel> albumModels);
  Future<void> deleteAllAlbums();

  /// Updates the cover of a single album and of all songs belonging to it.
  Future<void> updateAlbumCover(
    AlbumModel album, {
    required String? albumArtPath,
    required Color? color,
    required bool customCover,
  });

  Future<void> insertArtists(List<ArtistModel> artistModels);
  Future<void> deleteAllArtists();

  Future<void> updateArtistCover(
    ArtistModel artist, {
    required String? coverPath,
    required Color? color,
    required bool customCover,
  });

  Future<void> setAlbumOfDay(AlbumOfDay albumOfDay);
  Future<AlbumOfDay?> getAlbumOfDay();
  Future<void> setArtistOfDay(ArtistOfDay artistOfDay);
  Future<ArtistOfDay?> getArtistOfDay();

  Future<List<ArtistModel>> searchArtists(String searchText, {int? limit});
  Future<List<AlbumModel>> searchAlbums(String searchText, {int? limit});
  Future<List<SongModel>> searchSongs(String searchText, {int? limit});

  Future<int?> getAlbumId(String? title, String? artist, int? year);

  Stream<Set<String>> get blockedFilesStream;

  /// Add the given [paths] to the list of blocked files. Optionally [delete] existing db entries.
  Future<void> addBlockedFiles(List<String> paths, bool delete);
  Future<void> removeBlockedFiles(List<String> paths);

  Future<void> cleanupDatabase();

  Future<List<SongModel>> getSongs();
  Future<List<AlbumModel>> getAlbums();
  Future<List<ArtistModel>> getArtists();
  Future<List<String>> getBlockedFiles();

  Future<void> importSongMetadata(Map<String, Map> data);
}
