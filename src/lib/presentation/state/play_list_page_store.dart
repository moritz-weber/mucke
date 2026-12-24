import 'package:mobx/mobx.dart';

import '../../domain/entities/playlist.dart';
import '../../domain/entities/removed_entries.dart';
import '../../domain/entities/song.dart';
import '../../domain/repositories/music_data_repository.dart';
import 'selection_store.dart';

part 'play_list_page_store.g.dart';

class PlaylistPageStore extends _PlaylistPageStore with _$PlaylistPageStore {
  PlaylistPageStore({
    required Playlist playlist,
    required MusicDataRepository musicDataRepository,
  }) : super(playlist, musicDataRepository);
}

abstract class _PlaylistPageStore with Store {
  _PlaylistPageStore(this._playlist, this._musicDataRepository);

  final Playlist _playlist;

  final MusicDataRepository _musicDataRepository;

  final selection = SelectionStore();
  late List<ReactionDisposer> _disposers;

  /// The latest removal, which can be undone.
  Future<List<RemovedPlaylistEntry>>? _removal;

  /// The songs that were just put back into the list by their position. They are highlighted for a
  /// short time.
  @observable
  Map<int, String> restoredSongs = {};

  @observable
  late ObservableStream<Playlist> playlistStream =
      _musicDataRepository.getPlaylistStream(_playlist.id).asObservable();

  @observable
  late ObservableStream<List<Song>> playlistSongStream =
      _musicDataRepository.getPlaylistSongStream(_playlist).asObservable(initialValue: []);

  Future<void> removeSongs(List<int> positions) async {
    _removal = _musicDataRepository.removePlaylistEntries(_playlist.id, positions);
    await _removal;
  }

  /// Returns false, if there is nothing to undo (anymore).
  Future<bool> undoRemoval() async {
    final removal = _removal;
    if (removal == null) return false;
    _removal = null;
    final entries = await removal;
    _highlightRestoredSongs({for (final e in entries) e.position: e.songPath});
    return _musicDataRepository.restorePlaylistEntries(_playlist.id, entries);
  }

  @action
  void _highlightRestoredSongs(Map<int, String> songPaths) {
    restoredSongs = songPaths;
    Future.delayed(const Duration(milliseconds: 1500), _clearRestoredSongs);
  }

  @action
  void _clearRestoredSongs() {
    restoredSongs = {};
  }

  void setupReactions() {
    _disposers = [
      autorun((_) => selection.setItemCount(playlistSongStream.value?.length ?? 0)),
    ];
  }

  void dispose() {
    for (final d in _disposers) {
      d();
    }
  }
}
