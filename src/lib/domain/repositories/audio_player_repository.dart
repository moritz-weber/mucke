import 'package:rxdart/rxdart.dart';

import '../entities/audio_player_state.dart';
import '../entities/loop_mode.dart';
import '../entities/playable.dart';
import '../entities/playback_event.dart';
import '../entities/queue_item.dart';
import '../entities/removed_entries.dart';
import '../entities/shuffle_mode.dart';
import '../entities/song.dart';
import '../modules/managed_queue_info.dart';

abstract class AudioPlayerInfoRepository {
  /// The structural player state.
  ///
  /// Every snapshot is self-consistent and is emitted as a unit by the single writer,
  /// so consumers never observe an inconsistent state (e.g. a new index with an old queue).
  ///
  /// The individual `*Stream` projections below are kept for consumers that only
  /// care about a single field; new code that needs more than one structural field
  /// should read them from one snapshot here instead.
  ///
  /// Snapshot equality includes the [Song] content of the queue, so consumers
  /// deduping on the snapshot (e.g. `.distinct()`, MobX `reportWrite`) are
  /// notified when a song attribute such as the like count changes.
  ValueStream<AudioPlayerState> get stateStream;

  ValueStream<ShuffleMode> get shuffleModeStream;
  ValueStream<LoopMode> get loopModeStream;
  ValueStream<Playable> get playableStream;

  /// The queue as a list of songs, projected from [stateStream].
  ValueStream<List<Song>> get queueStream;

  /// The index of the current song, projected from [stateStream].
  ValueStream<int?> get currentIndexStream;

  /// The song the player is currently on, including personalization data.
  ///
  /// Projected from [stateStream] and deduped on [Song] equality, so a
  /// personalization edit for the current song is emitted even though the
  /// structural snapshot is unchanged. Seeded with `null` until the first real
  /// song; late subscribers replay the latest value.
  ///
  /// Note that `Song` equality does not include lyrics, album art and color:
  /// edits touching only those fields are not emitted.
  ValueStream<Song?> get currentSongStream;
  Stream<PlaybackEvent> get playbackEventStream;
  Stream<bool> get playingStream;
  Stream<Duration> get positionStream;

  ManagedQueueInfo get managedQueueInfo;
}

abstract class AudioPlayerRepository extends AudioPlayerInfoRepository {
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<bool> seekToNext();
  Future<void> seekToPrevious();
  Future<void> seekToIndex(int index);

  /// Seek to a relative position of the current track.
  Future<void> seekToPosition(double position);
  // Future<void> dispose();  // TODO: unused

  Future<void> initQueue(
    List<QueueItem> queueItems,
    List<QueueItem> availableSongs,
    Playable playable,
    int? index,
  );

  /// Create and load a queue from [songs] according to current AudioPlayer settings.
  Future<void> loadSongs({
    required List<Song> songs,
    required int initialIndex,
    required Playable playable,
    bool keepInitialIndex,
  });
  Future<void> addToQueue(List<Song> songs);
  Future<void> playNext(List<Song> songs);
  Future<void> addToNext(List<Song> songs);
  Future<void> moveQueueItem(int oldIndex, int newIndex);

  /// Remove the queue items at the given [indices] and return what was removed.
  Future<RemovedQueueItems> removeQueueIndices(List<int> indices);

  /// Put items removed by [removeQueueIndices] back to their original positions
  /// without affecting the current song.
  /// Returns false, if the queue has been replaced since the removal.
  Future<bool> restoreQueueItems(RemovedQueueItems removed);

  /// Set the ShuffleMode.
  Future<void> setShuffleMode(ShuffleMode shuffleMode, {bool updateQueue});
  Future<void> setLoopMode(LoopMode loopMode);

  /// Current scope: update song information in queue, don't affect playback/queue.
  Future<void> updateSongs(Map<String, Song> songs);

  /// Remove the songs with the given paths from queue and available songs.
  /// Used for songs blocked with delete and for songs whose files disappeared
  /// from disk (detected by a rescan).
  Future<void> removeBlockedSongs(List<String> paths);
}
