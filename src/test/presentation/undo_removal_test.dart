import 'package:flutter_test/flutter_test.dart';

import 'package:mucke/domain/entities/playlist.dart';
import 'package:mucke/domain/entities/queue_item.dart';
import 'package:mucke/domain/entities/removed_entries.dart';
import 'package:mucke/domain/entities/shuffle_mode.dart';
import 'package:mucke/domain/entities/song.dart';
import 'package:mucke/domain/repositories/music_data_repository.dart';
import 'package:mucke/presentation/state/audio_store.dart';
import 'package:mucke/presentation/state/play_list_page_store.dart';
import 'package:mucke/presentation/state/queue_page_store.dart';

class FakeMusicDataRepository extends Fake implements MusicDataRepository {
  final List<List<int>> restored = [];

  @override
  Future<List<RemovedPlaylistEntry>> removePlaylistEntries(int playlistId, List<int> indices) async =>
      [for (final i in indices) RemovedPlaylistEntry(songPath: '$i', position: i)];

  @override
  Future<bool> restorePlaylistEntries(int playlistId, List<RemovedPlaylistEntry> entries) async {
    restored.add([for (final e in entries) e.position]);
    return true;
  }
}

class FakeSong extends Fake implements Song {
  FakeSong(this.path);

  @override
  final String path;
}

class FakeAudioStore extends Fake implements AudioStore {
  final List<int> restored = [];
  int _queueId = 0;

  @override
  int get queueLength => 3;

  @override
  Future<RemovedQueueItems> removeQueueIndices(List<int> indices) async =>
      RemovedQueueItems(
        queueId: ++_queueId,
        items: [
          for (final i in indices)
            RemovedQueueItem(
              queueItem: QueueItem(FakeSong('$i'), originalIndex: i, isAvailable: true),
              queueIndex: i,
              availableIndex: i,
            ),
        ],
      );

  @override
  Future<bool> restoreQueueItems(RemovedQueueItems removed) async {
    restored.add(removed.queueId);
    return true;
  }
}

void main() {
  test('PlaylistPageStore should undo the latest removal once', () async {
    final repository = FakeMusicDataRepository();
    final sut = PlaylistPageStore(
      playlist: Playlist(
        id: 1,
        name: '',
        iconString: '',
        gradientString: '',
        timeChanged: DateTime(2020),
        timeCreated: DateTime(2020),
        timeLastPlayed: DateTime(2020),
        shuffleMode: ShuffleMode.none,
      ),
      musicDataRepository: repository,
    );

    expect(await sut.undoRemoval(), false);
    await sut.removeSongs([1]);
    // undo has to wait until the songs are removed
    sut.removeSongs([2, 4]);
    expect(await sut.undoRemoval(), true);
    expect(sut.restoredSongs, {2: '2', 4: '4'});
    await Future.delayed(const Duration(milliseconds: 1600));
    expect(sut.restoredSongs, isEmpty);
    expect(await sut.undoRemoval(), false);
    expect(repository.restored, [
      [2, 4]
    ]);
  });

  test('QueuePageStore should undo the latest removal once', () async {
    final audioStore = FakeAudioStore();
    final sut = QueuePageStore(audioStore: audioStore);

    expect(await sut.undoRemoval(), false);
    await sut.removeSongs([1]);
    sut.removeSongs([2]);
    sut.selectAll();
    expect(await sut.undoRemoval(), true);
    expect(sut.restoredSongs, {2: '2'});
    expect(sut.isSelected, [false, false, false]);
    expect(await sut.undoRemoval(), false);
    expect(audioStore.restored, [2]);
  });
}
