import 'package:mobx/mobx.dart';

import '../../domain/entities/removed_entries.dart';
import 'audio_store.dart';

part 'queue_page_store.g.dart';

class QueuePageStore extends _QueuePageStore with _$QueuePageStore {
  QueuePageStore({
    required AudioStore audioStore,
  }) : super(audioStore);
}

abstract class _QueuePageStore with Store {
  _QueuePageStore(
    this._audioStore,
  ) {
    reset();
  }

  final AudioStore _audioStore;

  /// The latest removal, which can be undone.
  Future<RemovedQueueItems>? _removal;

  /// The songs that were just put back into the list by their position. They are highlighted for a
  /// short time.
  @observable
  Map<int, String> restoredSongs = {};

  @observable
  bool isMultiSelectEnabled = false;

  @observable
  ObservableList<bool> isSelected = ObservableList();

  @computed
  bool get isAllSelected => isSelected.every((e) => e);

  @action
  void reset() {
    isSelected = List.generate(_audioStore.queueLength, (index) => false).asObservable();
    isMultiSelectEnabled = false;
  }

  @action
  void toggleMultiSelect() {
    if (!isMultiSelectEnabled) {
      isSelected = List.generate(_audioStore.queueLength, (index) => false).asObservable();
    }
    isMultiSelectEnabled = !isMultiSelectEnabled;
  }

  @action
  void setSelected(bool selected, int index) {
    isSelected[index] = selected;
  }

  @action
  void selectAll() {
    isSelected = List.generate(_audioStore.queueLength, (index) => true).asObservable();
  }

  @action
  void deselectAll() {
    isSelected = List.generate(_audioStore.queueLength, (index) => false).asObservable();
  }

  Future<void> removeSongs(List<int> indices) async {
    _removal = _audioStore.removeQueueIndices(indices);
    await _removal;
  }

  /// Returns false, if there is nothing to undo (anymore).
  Future<bool> undoRemoval() async {
    final removal = _removal;
    if (removal == null) return false;
    _removal = null;
    final removed = await removal;
    _highlightRestoredSongs({
      for (final item in removed.items) item.queueIndex: item.queueItem.song.path,
    });
    final success = await _audioStore.restoreQueueItems(removed);
    // the selection is based on positions, which refer to other songs now
    deselectAll();
    return success;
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

  void dispose() {}
}
