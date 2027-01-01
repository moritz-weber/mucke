import 'package:mobx/mobx.dart';

import '../../defaults.dart';
import '../../domain/repositories/music_data_repository.dart';
import '../../domain/repositories/settings_repository.dart';

part 'settings_store.g.dart';

class SettingsStore extends _SettingsStore with _$SettingsStore {
  SettingsStore({
    required SettingsRepository settingsRepository,
    required MusicDataRepository musicDataRepository,
  }) : super(settingsRepository, musicDataRepository);
}

abstract class _SettingsStore with Store {
  _SettingsStore(
    this._settingsRepository,
    this._musicDataRepository,
  );

  final SettingsRepository _settingsRepository;
  final MusicDataRepository _musicDataRepository;

  @observable
  late ObservableStream<List<String>> libraryFoldersStream =
      _settingsRepository.libraryFoldersStream.asObservable(initialValue: []);

  @observable
  late ObservableStream<String> fileExtensionsStream =
      _settingsRepository.fileExtensionsStream.asObservable(initialValue: '');

  @observable
  late ObservableStream<String> artistCoverFileStemsStream =
      _settingsRepository.artistCoverFileStemsStream.asObservable(
    initialValue: ARTIST_COVER_FILE_STEMS,
  );

  @observable
  late ObservableStream<Set<String>> blockedFilesStream =
      _musicDataRepository.blockedFilesStream.asObservable(initialValue: {});

  @observable
  late ObservableStream<int> listenedPercentageStream =
      _settingsRepository.listenedPercentageStream.asObservable();

  @observable
  late ObservableStream<int> swipeThresholdStream =
      _settingsRepository.swipeThresholdStream.asObservable(
    initialValue: DEFAULT_SWIPE_THRESHOLD_PERCENTAGE,
  );

  @computed
  double get swipeThreshold =>
      (swipeThresholdStream.value ?? DEFAULT_SWIPE_THRESHOLD_PERCENTAGE) / 100;

  @computed
  int get numBlockedFiles => blockedFilesStream.value!.length;

  @observable
  late ObservableStream<bool> playAlbumsInOrderStream =
      _settingsRepository.playAlbumsInOrderStream.asObservable(
    initialValue: false,
  );

    @observable
  late ObservableStream<bool> manageExternalStorageGranted =
      _settingsRepository.manageExternalStorageGranted.asObservable(
    initialValue: _settingsRepository.manageExternalStorageGranted.valueOrNull ?? false,
  );

  Future<void> addLibraryFolder(String? path) async {
    await _settingsRepository.addLibraryFolder(path);
  }

  Future<void> removeLibraryFolder(String? path) async {
    await _settingsRepository.removeLibraryFolder(path);
  }

  Future<void> setFileExtensions(String? extensions) async {
    if (extensions != null) await _settingsRepository.setFileExtension(extensions);
  }

  Future<void> setArtistCoverFileStems(String? fileStems) async {
    if (fileStems != null) {
      await _settingsRepository.setArtistCoverFileStems(fileStems);
    }
  }

  Future<void> addBlockedFiles(List<String> paths, {bool delete = true}) async {
    await _musicDataRepository.addBlockedFiles(paths, delete);
  }

  Future<void> removeBlockedFiles(List<String> paths) async {
    await _musicDataRepository.removeBlockedFiles(paths);
  }

  Future<void> setPlayAlbumsInOrder(bool playInOrder) async {
    await _settingsRepository.setPlayAlbumsInOrder(playInOrder);
  }

  Future<void> setListenedPercentage(int percentage) async {
    await _settingsRepository.setListenedPercentage(percentage);
  }

  Future<void> setSwipeThreshold(int percentage) async {
    await _settingsRepository.setSwipeThreshold(percentage);
  }

  Future<void> setManageExternalStorageGranted(bool granted) async {
    await _settingsRepository.setManageExternalStorageGranted(granted);
  }

  void dispose() {}
}
