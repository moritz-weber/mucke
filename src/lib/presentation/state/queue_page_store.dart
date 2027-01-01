import 'package:mobx/mobx.dart';

import '../../domain/entities/removed_entries.dart';
import 'audio_store.dart';
import 'removal_undo_controller.dart';

part 'queue_page_store.g.dart';

class QueuePageStore extends _QueuePageStore with _$QueuePageStore {
  QueuePageStore({
    required AudioStore audioStore,
  }) : super(audioStore);
}

abstract class _QueuePageStore with Store {
  _QueuePageStore(AudioStore audioStore) : _audioStore = audioStore {
    _undoController = RemovalUndoController<RemovedQueueItems>(
      restore: audioStore.restoreQueueItems,
      getHighlightKeys: (removed) => {
        for (final item in removed.items) item.queueIndex: item.queueItem.song.path
      },
      onHighlight: (songs) => runInAction(() {
        restoredSongs = songs;
      }),
      onClearHighlight: () => runInAction(() {
        restoredSongs = {};
      }),
    );
    reset();
  }

  final AudioStore _audioStore;
  late final RemovalUndoController<RemovedQueueItems> _undoController;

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

  Future<void> removeSongs(List<int> indices) =>
      _undoController.trackRemoval(_audioStore.removeQueueIndices(indices));

  /// Returns false, if there is nothing to undo (anymore).
  Future<bool> undoRemoval() => _undoController.undo(onUndone: deselectAll);

  void dispose() => _undoController.dispose();
}
