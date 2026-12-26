import 'package:mobx/mobx.dart';

import '../../domain/entities/custom_list.dart';
import '../../domain/entities/playlist.dart';
import '../../domain/entities/shuffle_mode.dart';
import '../../domain/entities/song.dart';
import '../../domain/repositories/music_data_repository.dart';
import '../gradients.dart';
import '../icons.dart';
import 'cover_customization_store.dart';

part 'playlist_form_store.g.dart';

class PlaylistCopy {
  const PlaylistCopy({required this.name, required this.original, required this.songs});

  final String name;
  final CustomList original;
  final List<Song> songs;
}

class PlaylistFormStore extends _PlaylistStore with _$PlaylistFormStore {
  PlaylistFormStore({
    required MusicDataRepository musicDataRepository,
    Playlist? playlist,
    PlaylistCopy? copy,
  }) : super(musicDataRepository, playlist, copy);
}

abstract class _PlaylistStore with Store {
  _PlaylistStore(
    this._musicDataRepository,
    this._playlist,
    this._copy,
  );

  final MusicDataRepository _musicDataRepository;
  final Playlist? _playlist;
  final PlaylistCopy? _copy;

  late final CustomList? _initialValues = _playlist ?? _copy?.original;

  final FormErrorState error = FormErrorState();

  late CoverCustomizationStore cover = CoverCustomizationStore(
    iconString: _initialValues?.iconString ?? CUSTOM_ICONS.keys.first,
    gradientString: _initialValues?.gradientString ?? CUSTOM_GRADIENTS.keys.first,
  );

  @observable
  late String? name = _playlist?.name ?? _copy?.name;

  @observable
  late ShuffleMode? shuffleMode = _initialValues?.shuffleMode;
  @computed
  int get shuffleModeIndex => _shuffleModeIndex(shuffleMode);
  @action
  void setShuffleModeIndex(int index) {
    shuffleMode = _intToShuffleMode(index);
  }

  Future<void> save() async {
    if (_playlist == null) {
      await _createPlaylist();
    } else {
      _updatePlaylist();
    }
  }

  late List<ReactionDisposer> _disposers;

  void setupValidations() {
    _disposers = [
      reaction((_) => name, _validateName),
    ];
  }

  void dispose() {
    for (final d in _disposers) {
      d();
    }
  }

  void validateAll() {
    _validateName(name);
  }

  void _validateName(String? name) {
    error.name = name == null || name == '';
  }

  Future<void> _createPlaylist() async {
    await _musicDataRepository.insertPlaylist(
      name!,
      cover.iconString,
      cover.gradientString,
      shuffleMode,
      songs: _copy?.songs ?? [],
    );
  }

  Future<void> _updatePlaylist() async {
    await _musicDataRepository.updatePlaylist(
      Playlist(
        id: _playlist!.id,
        name: name!,
        iconString: cover.iconString,
        gradientString: cover.gradientString,
        shuffleMode: shuffleMode,
        timeChanged: DateTime.now(),
        timeCreated: _playlist!.timeCreated,
        timeLastPlayed: _playlist!.timeLastPlayed,
      ),
    );
  }
}

class FormErrorState = _FormErrorState with _$FormErrorState;

abstract class _FormErrorState with Store {
  @observable
  bool name = false;

  @computed
  bool get hasErrors => name;
}

int _shuffleModeIndex(ShuffleMode? shuffleMode) {
  if (shuffleMode == null) return 0;
  switch (shuffleMode) {
    case ShuffleMode.none:
      return 1;
    case ShuffleMode.standard:
      return 2;
    case ShuffleMode.plus:
      return 3;
  }
}

ShuffleMode? _intToShuffleMode(int index) {
  switch (index) {
    case 1:
      return ShuffleMode.none;
    case 2:
      return ShuffleMode.standard;
    case 3:
      return ShuffleMode.plus;
  }
  return null;
}
