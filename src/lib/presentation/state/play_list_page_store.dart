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
    return _musicDataRepository.restorePlaylistEntries(_playlist.id, await removal);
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
