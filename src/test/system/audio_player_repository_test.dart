import 'package:flutter_test/flutter_test.dart';
import 'package:mucke/domain/entities/loop_mode.dart';
import 'package:mucke/domain/modules/dynamic_queue.dart';
import 'package:mucke/system/datasources/audio_player_data_source.dart';
import 'package:mucke/system/models/song_model.dart';
import 'package:mucke/system/repositories/audio_player_repository_impl.dart';
import 'package:rxdart/rxdart.dart';

import '../data/in_flames_clayman.dart';
import '../domain/modules/dynamic_queue_test.mocks.dart';

/// Keeps track of the queue and never touches the current song unless it is removed.
class FakeAudioPlayerDataSource extends Fake implements AudioPlayerDataSource {
  List<SongModel> queue = [];
  int loadCount = 0;
  final BehaviorSubject<int> indexSubject = BehaviorSubject();

  SongModel get currentSong => queue[indexSubject.value];

  @override
  ValueStream<int> get currentIndexStream => indexSubject.stream;
  @override
  ValueStream<Duration> get positionStream => BehaviorSubject();
  @override
  ValueStream<Duration?> get durationStream => BehaviorSubject();
  @override
  ValueStream<bool> get playingStream => BehaviorSubject.seeded(true);

  @override
  Future<void> stop() async {}

  @override
  Future<void> setLoopMode(LoopMode loopMode) async {}

  @override
  Future<void> loadQueue({required List<SongModel> queue, required int initialIndex}) async {
    loadCount++;
    this.queue = queue;
    indexSubject.add(initialIndex);
  }

  @override
  Future<void> addToQueue(List<SongModel> songs) async => queue.addAll(songs);

  @override
  Future<void> removeQueueIndices(List<int> indices) async {
    int index = indexSubject.value;
    for (final i in indices.toList()..sort((a, b) => b.compareTo(a))) {
      queue.removeAt(i);
      if (i < index) index--;
    }
    indexSubject.add(index);
  }

  @override
  Future<void> replaceQueueAroundIndex({
    required List<SongModel> before,
    required List<SongModel> after,
    required int index,
  }) async {
    queue = [...before, queue[index], ...after];
    indexSubject.add(before.length);
  }
}

void main() {
  late AudioPlayerRepositoryImpl sut;
  late FakeAudioPlayerDataSource dataSource;

  setUp(() async {
    dataSource = FakeAudioPlayerDataSource();
    sut = AudioPlayerRepositoryImpl(dataSource, DynamicQueue(MockMusicDataRepository()));
    await sut.loadSongs(songs: claymanSongs, initialIndex: 4, playable: clayman);
  });

  void expectConsistent() {
    expect(sut.stateStream.value.queue.map((e) => e.song), dataSource.queue);
    expect(sut.stateStream.value.currentIndex, dataSource.indexSubject.value);
  }

  test('should restore queue items without changing the current song', () async {
    for (final indices in [
      [0],
      [3],
      [5],
      [claymanSongs.length - 1],
      [1, 3, 5, 9],
    ]) {
      final song = dataSource.currentSong;
      final removed = await sut.removeQueueIndices(indices);
      await pumpEventQueue();
      expect(dataSource.currentSong, song);

      expect(await sut.restoreQueueItems(removed), true);
      await pumpEventQueue();
      expect(dataSource.queue, claymanSongs);
      expect(dataSource.currentSong, song);
      expectConsistent();
    }
    expect(dataSource.loadCount, 1);
  });

  test('should keep playing the next song when restoring the previously playing song', () async {
    final removed = await sut.removeQueueIndices([4]);
    await pumpEventQueue();
    expect(dataSource.currentSong, claymanSongs[5]);

    await sut.restoreQueueItems(removed);
    await pumpEventQueue();
    expect(dataSource.queue, claymanSongs);
    expect(dataSource.currentSong, claymanSongs[5]);
    expectConsistent();
    expect(dataSource.loadCount, 1);
  });

  test('should restore a completely removed queue', () async {
    final removed = await sut.removeQueueIndices(List.generate(claymanSongs.length, (i) => i));
    await pumpEventQueue();
    expect(dataSource.queue, isEmpty);

    expect(await sut.restoreQueueItems(removed), true);
    await pumpEventQueue();
    expect(dataSource.queue, claymanSongs);
    expectConsistent();
  });

  test('should not restore items into a different queue', () async {
    final removed = await sut.removeQueueIndices([1]);
    await sut.loadSongs(songs: claymanSongs.sublist(3), initialIndex: 0, playable: clayman);

    expect(await sut.restoreQueueItems(removed), false);
    await pumpEventQueue();
    expect(dataSource.queue, claymanSongs.sublist(3));
    expectConsistent();
  });
}
