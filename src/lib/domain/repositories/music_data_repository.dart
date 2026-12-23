import 'dart:typed_data';

import 'package:rxdart/rxdart.dart';

import '../entities/album.dart';
import '../entities/artist.dart';
import '../entities/cover_crop.dart';
import '../entities/custom_list.dart';
import '../entities/enums.dart';
import '../entities/home_widgets/playlists.dart';
import '../entities/playlist.dart';
import '../entities/scan_result.dart';
import '../entities/shuffle_mode.dart';
import '../entities/smart_list.dart';
import '../entities/song.dart';

abstract class MusicDataInfoRepository {
  ValueStream<int?> get numFileStream;
  ValueStream<int?> get progressStream;
  Stream<Map<String, Song>> get songUpdateStream;
  Stream<List<String>> get songRemovalStream;

  /// Song attribute changes written by the scanner (lyrics, cover, color, ...).
  ///
  /// Emitted once per completed scan, keyed by path like [songUpdateStream].
  /// These updates do not go through [songUpdateStream]: scanner runs are not
  /// user edits, and `songUpdateStream` implies apply-before-DB-write
  /// semantics (UI first, persistence after) which a long-running scan would
  /// violate.
  Stream<Map<String, Song>> get songScanUpdateStream;

  Future<Song> getSongByPath(String path);
  Stream<Song> getSongStream(String path);
  Stream<List<Song>> get songsStream;
  Stream<List<Song>> getAlbumSongStream(Album album);
  Stream<List<Song>> getArtistSongStream(Artist artist);
  Stream<List<Song>> getArtistHighlightedSongStream(Artist artist);
  Stream<List<Song>> getPlaylistSongStream(Playlist playlist);
  Stream<List<Song>> getSmartListSongStream(SmartList smartList);
  Future<List<Song>> getPredecessors(Song song);
  Future<List<Song>> getSuccessors(Song song);
  Future<List<bool>> isSongFirstLast(Song song);

  Stream<List<Playlist>> get playlistsStream;
  Stream<Playlist> getPlaylistStream(int playlistId);

  Stream<List<SmartList>> get smartListsStream;
  Stream<SmartList> getSmartListStream(int smartListId);

  Stream<List<CustomList>> getCustomListsStream({
    HomePlaylistsOrder orderCriterion = HomePlaylistsOrder.name,
    OrderDirection orderDirection = OrderDirection.ascending,
    HomePlaylistsFilter filter = HomePlaylistsFilter.both,
    int? limit,
  });

  Stream<List<Album>> get albumStream;
  Stream<List<Album>> getArtistAlbumStream(Artist artist);
  Future<int?> getAlbumId(String title, String artist, int? year);

  Stream<List<Artist>> get artistStream;

  ValueStream<Album?> get albumOfDayStream;
  ValueStream<Artist?> get artistOfDayStream;

  Future<List<Artist>> searchArtists(String searchText, {int? limit});
  Future<List<Album>> searchAlbums(String searchText, {int? limit});
  Future<List<Song>> searchSongs(String searchText, {int? limit});
  Future<List<SmartList>> searchSmartLists(String searchText, {int? limit});
  Future<List<Playlist>> searchPlaylists(String searchText, {int? limit});

  ValueStream<Set<String>> get blockedFilesStream;
}

abstract class MusicDataRepository extends MusicDataInfoRepository {
  Future<ScanResult> updateDatabase({bool force = false});

  /// Sets a user-provided cover image for [album].
  ///
  /// [imageBytes] are the raw bytes of the image the user picked and [crop]
  /// is the selected area. The image is cropped, downscaled and stored. The
  /// album and all of its songs are updated to use the new cover, and the
  /// accent color is regenerated. Without [crop], a centered square is used.
  Future<void> setAlbumCover(
    Album album,
    Uint8List imageBytes, {
    CoverCrop? crop,
  });

  /// Restores an exported custom cover from a local image file.
  Future<void> restoreAlbumCover(
    Album album, {
    required String imagePath,
    required int? color,
  });

  /// Restores the cover that the library scan found for [album], or removes the
  /// cover if the scan did not find one.
  Future<void> resetAlbumCover(Album album);

  Future<void> setArtistCover(
    Artist artist,
    Uint8List imageBytes, {
    CoverCrop? crop,
  });

  Future<void> restoreArtistCover(
    Artist artist, {
    required String imagePath,
    required int? color,
  });

  Future<void> resetArtistCover(Artist artist);

  /// Deletes custom cover files that are no longer referenced by the database.
  ///
  /// Custom covers are not deleted when they are replaced, so that the UI keeps
  /// showing them until the cover update reaches the album stream. This
  /// housekeeping removes them afterwards; call it once on startup and
  /// fire-and-forget after each cover change.
  Future<void> cleanupCustomCovers();

  Future<void> setSongsBlockLevel(List<Song> songs, int blockLevel);

  Future<void> setLikeCount(List<Song> songs, int count);
  Future<void> incrementLikeCount(Song song);

  Future<Song> incrementPlayCount(Song song);

  Future<Song> togglePreviousSongLink(Song song);
  Future<Song> toggleNextSongLink(Song song);

  Future<void> insertPlaylist(
    String name,
    String iconString,
    String gradientString,
    ShuffleMode? shuffleMode,
  );
  Future<void> updatePlaylist(Playlist playlist);
  Future<void> removePlaylist(Playlist playlist);
  Future<void> addSongsToPlaylist(Playlist playlist, List<Song> songs);
  Future<void> removePlaylistEntry(int playlistId, int index);
  Future<void> movePlaylistEntry(int playlistId, int oldIndex, int newIndex);

  Future<void> insertSmartList({
    required String name,
    required Filter filter,
    required OrderBy orderBy,
    required String iconString,
    required String gradientString,
    ShuffleMode? shuffleMode,
  });
  Future<void> updateSmartList(SmartList smartList);
  Future<void> removeSmartList(SmartList smartList);

  Future<void> addBlockedFiles(List<String> paths, bool delete);
  Future<void> removeBlockedFiles(List<String> paths);
}
