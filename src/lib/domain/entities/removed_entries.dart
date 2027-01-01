import 'queue_item.dart';

/// A song that was removed from a playlist, along with the position it had
/// before any of the songs removed in the same step were gone.
class RemovedPlaylistEntry {
  const RemovedPlaylistEntry({required this.songPath, required this.position});

  final String songPath;
  final int position;
}

/// The result of removing items from the queue. Contains everything that is
/// needed to put them back.
class RemovedQueueItems {
  const RemovedQueueItems({required this.queueId, required this.items});

  /// Identifies the queue the items were removed from.
  final int queueId;

  /// The removed items in the order of their removal.
  final List<RemovedQueueItem> items;
}

class RemovedQueueItem {
  const RemovedQueueItem({
    required this.queueItem,
    required this.queueIndex,
    required this.availableIndex,
  });

  final QueueItem queueItem;

  /// The index in the queue at the time of the removal.
  final int queueIndex;

  /// The index in the list of available songs at the time of the removal.
  /// Negative, if the item was not part of that list (e.g. linked songs).
  final int availableIndex;
}
