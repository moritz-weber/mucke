import 'package:mobx/mobx.dart';

import '../../domain/entities/playlist.dart';
import '../../domain/entities/removed_entries.dart';
import '../../domain/entities/song.dart';
import '../../domain/repositories/music_data_repository.dart';
import 'removal_undo_controller.dart';
import 'selection_store.dart';

part 'play_list_page_store.g.dart';

class PlaylistPageStore extends _PlaylistPageStore with _$PlaylistPageStore {
  PlaylistPageStore({
    required Playlist playlist,
    required MusicDataRepository musicDataRepository,
  }) : super(playlist, musicDataRepository);
}

abstract class _PlaylistPageStore with Store {
  _PlaylistPageStore(Playlist playlist, MusicDataRepository musicDataRepository)
      : _playlist = playlist,
        _musicDataRepository = musicDataRepository {
    _undoController = RemovalUndoController<List<RemovedPlaylistEntry>>(
      restore: (entries) =>
          musicDataRepository.restorePlaylistEntries(playlist.id, entries),
      getHighlightKeys: (entries) => {
        for (final e in entries) e.position: e.songPath
      },
      onHighlight: (songs) => runInAction(() {
        restoredSongs = songs;
      }),
      onClearHighlight: () => runInAction(() {
        restoredSongs = {};
      }),
    );
  }

  final Playlist _playlist;

  final MusicDataRepository _musicDataRepository;
  late final RemovalUndoController<List<RemovedPlaylistEntry>> _undoController;

  final selection = SelectionStore();
  late List<ReactionDisposer> _disposers;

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

  Future<void> removeSongs(List<int> positions) => _undoController.trackRemoval(
        _musicDataRepository.removePlaylistEntries(_playlist.id, positions),
      );

  /// Returns false, if there is nothing to undo (anymore).
  Future<bool> undoRemoval() => _undoController.undo();

  void setupReactions() {
    _disposers = [
      autorun((_) => selection.setItemCount(playlistSongStream.value?.length ?? 0)),
    ];
  }

  void dispose() {
    _undoController.dispose();
    for (final d in _disposers) {
      d();
    }
  }
}
