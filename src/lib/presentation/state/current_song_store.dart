import 'package:mobx/mobx.dart';

import '../../domain/entities/song.dart';
import '../../domain/repositories/music_data_repository.dart';
import 'audio_store.dart';

part 'current_song_store.g.dart';

/// The song the player is currently on, including personalization data.
///
/// [AudioStore.currentSong] is structural: it carries the song identity, and
/// its equality is path based, so personalization edits (like count, play
/// count, block level, links) never produce a new player snapshot. This store
/// combines the player's current song with the edits published by
/// [MusicDataInfoRepository.songUpdateStream], so consumers get one observable
/// that is fresh for both.
class CurrentSongStore extends _CurrentSongStore with _$CurrentSongStore {
  CurrentSongStore({
    required AudioStore audioStore,
    required MusicDataInfoRepository musicDataInfoRepository,
  }) : super(audioStore, musicDataInfoRepository);
}

abstract class _CurrentSongStore with Store {
  _CurrentSongStore(
    this._audioStore,
    this._musicDataInfoRepository,
  ) {
    _musicDataInfoRepository.songUpdateStream.listen(_onSongUpdates);
  }

  final AudioStore _audioStore;

  final MusicDataInfoRepository _musicDataInfoRepository;

  /// The latest personalization data for the song the player is on.
  ///
  /// Kept across structural player snapshots; it is only replaced when the
  /// player moves to another song or when new data for the current song is
  /// published.
  @observable
  Song? _personalizedSong;

  void _onSongUpdates(Map<String, Song> songs) {
    final playingSong = _audioStore.currentSong;
    if (playingSong == null) return;

    final updatedSong = songs[playingSong.path];
    if (updatedSong == null) return;

    runInAction(() => _personalizedSong = updatedSong);
  }

  /// The current song with personalization data applied.
  ///
  /// Falls back to the player's song while no personalization data has been
  /// published for it yet.
  @computed
  Song? get song {
    final playingSong = _audioStore.currentSong;
    if (playingSong == null) return null;

    final personalizedSong = _personalizedSong;
    if (personalizedSong == null || personalizedSong.path != playingSong.path) {
      return playingSong;
    }
    return personalizedSong;
  }
}
