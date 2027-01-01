import '../../domain/entities/removed_entries.dart';
import '../../domain/entities/shuffle_mode.dart';
import '../../domain/entities/smart_list.dart';
import '../models/playlist_model.dart';
import '../models/smart_list_model.dart';
import '../models/song_model.dart';

abstract class PlaylistDataSource {
  Stream<List<PlaylistModel>> get playlistsStream;
  Stream<PlaylistModel> getPlaylistStream(int playlistId);
  Future<void> insertPlaylist(
    String name,
    String iconString,
    String gradientString,
    ShuffleMode? shuffleMode, {
    List<SongModel> songs = const [],
  });
  Future<void> updatePlaylist(PlaylistModel playlist);
  Future<void> removePlaylist(PlaylistModel playlist);
  Future<void> addSongsToPlaylist(PlaylistModel playlist, List<SongModel> songs);

  /// Remove the entries at the given [indices] and return what was removed.
  Future<List<RemovedPlaylistEntry>> removeIndices(int playlistId, List<int> indices);

  /// Put [entries] back to their original positions.
  /// Returns false, if the playlist does not exist anymore.
  Future<bool> restoreEntries(int playlistId, List<RemovedPlaylistEntry> entries);
  Future<void> moveEntry(int playlistId, int oldIndex, int newIndex);
  Stream<List<SongModel>> getPlaylistSongStream(PlaylistModel playlist);
  Future<List<PlaylistModel>> searchPlaylists(String searchText, {int? limit});
  Future<void> removeBlockedSongs(List<String> paths);

  Stream<List<SmartListModel>> get smartListsStream;
  Stream<SmartListModel> getSmartListStream(int smartListId);
  Future<void> insertSmartList(
    String name,
    Filter filter,
    OrderBy orderBy,
    String iconString,
    String gradientString,
    ShuffleMode? shuffleMode,
  );
  Future<void> updateSmartList(SmartListModel smartListModel);
  Future<void> removeSmartList(SmartListModel smartListModel);
  Stream<List<SongModel>> getSmartListSongStream(SmartListModel smartList);
  Future<List<SmartListModel>> searchSmartLists(String searchText, {int? limit});

  Future<List<SmartListModel>> getSmartlists();
  Future<List<PlaylistModel>> getPlaylists();
  Future<List<SongModel>> getPlaylistSongs(PlaylistModel playlist);

  Future<void> importPlaylist(Map<String, dynamic> playlistData, Map<String, Map> songData);
  Future<void> importSmartlist(Map<String, dynamic> smartlistData, Map<String, Map> artistData);
}
