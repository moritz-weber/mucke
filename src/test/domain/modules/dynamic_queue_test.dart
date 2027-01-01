import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';

import 'package:mucke/domain/entities/playable.dart';
import 'package:mucke/domain/entities/queue_item.dart';
import 'package:mucke/domain/entities/shuffle_mode.dart';
import 'package:mucke/domain/modules/dynamic_queue.dart';
import 'package:mucke/domain/repositories/music_data_repository.dart';
import 'package:mucke/system/models/queue_item_model.dart';
import 'package:mucke/system/models/song_model.dart';

import '../../data/beartooth_aggressive.dart';
import '../../data/in_flames_clayman.dart';
import '../../test_songs.dart';
@GenerateNiceMocks([MockSpec<MusicDataRepository>(), MockSpec<Playable>()])
import 'dynamic_queue_test.mocks.dart';

void main() {
  late DynamicQueue sut;
  late MockMusicDataRepository mockMusicDataRepository;

  setUp(() {
    mockMusicDataRepository = MockMusicDataRepository();
    sut = DynamicQueue(mockMusicDataRepository);
  });

  group('init', () {
    test(
      'should set playable',
      () async {
        // arrange
        final tQueue = <QueueItem>[];
        final tAvailableSongs = <QueueItem>[];
        final tPlayable = MockPlayable();

        // act
        sut.init(tQueue, tAvailableSongs, tPlayable);

        // assert
        expect(sut.playableStream.value, tPlayable);
      },
    );

    test(
      'should set queue',
      () async {
        // arrange
        final tQueue = <QueueItem>[
          QueueItem(song1, originalIndex: 0, isAvailable: true),
          QueueItem(song2, originalIndex: 1, isAvailable: true),
          QueueItem(song3, originalIndex: 2, isAvailable: true)
        ];
        final tAvailableSongs = <QueueItem>[
          QueueItem(song1, originalIndex: 0, isAvailable: true),
          QueueItem(song2, originalIndex: 1, isAvailable: true),
          QueueItem(song3, originalIndex: 2, isAvailable: true)
        ];

        final tPlayable = MockPlayable();

        // act
        sut.init(tQueue, tAvailableSongs, tPlayable);

        // assert
        expect(sut.queueItemsStream.value, tQueue);
        expect(sut.queue, [song1, song2, song3]);
      },
    );

    test(
      'should set available songs',
      () async {
        // arrange
        final tQueue = <QueueItem>[
          QueueItem(song1, originalIndex: 0, isAvailable: true),
          QueueItem(song2, originalIndex: 1, isAvailable: true),
          QueueItem(song3, originalIndex: 2, isAvailable: false)
        ];
        final tAvailableSongs = <QueueItem>[
          QueueItem(song1, originalIndex: 0, isAvailable: true),
          QueueItem(song2, originalIndex: 1, isAvailable: true),
          QueueItem(song3, originalIndex: 2, isAvailable: false)
        ];

        final tPlayable = MockPlayable();

        // act
        sut.init(tQueue, tAvailableSongs, tPlayable);

        // assert
        expect(sut.availableSongsStream.value, tAvailableSongs);
        expect(sut.availableSongs, [song1, song2]);
      },
    );

    test(
      'QueueItems missing in availableSongs get filtered out',
      () async {
        // arrange
        final tQueue = <QueueItem>[
          QueueItem(song1, originalIndex: 0, isAvailable: true),
          QueueItem(song2, originalIndex: 4, isAvailable: true),
        ];
        final tAvailableSongs = <QueueItem>[
          QueueItem(song1, originalIndex: 0, isAvailable: true),
          QueueItem(song2, originalIndex: 1, isAvailable: true),
          QueueItem(song3, originalIndex: 2, isAvailable: false)
        ];

        final tPlayable = MockPlayable();

        // act
        sut.init(tQueue, tAvailableSongs, tPlayable);

        // assert
        expect(sut.queueItemsStream.value, [QueueItem(song1, originalIndex: 0, isAvailable: true)]);
        expect(sut.queue, [song1]);
      },
    );
  });

  group('onSongsUpdated', () {
    final song1Model = SongModel(
      title: song1.title,
      album: song1.album,
      albumId: song1.albumId,
      artist: song1.artist,
      path: song1.path,
      duration: song1.duration,
      blockLevel: song1.blockLevel,
      discNumber: song1.discNumber,
      next: song1.next,
      previous: song1.previous,
      trackNumber: song1.trackNumber,
      likeCount: song1.likeCount,
      playCount: song1.playCount,
      timeAdded: song1.timeAdded,
      lastModified: DateTime(2020),
    );

    test(
      'should replace the song in the queue by path and return true',
      () async {
        // arrange
        final tAvailableSongs = <QueueItem>[
          QueueItemModel(song1Model, originalIndex: 0, isAvailable: true),
          QueueItemModel(
            song1Model,
            originalIndex: 1,
            isAvailable: true,
          ),
        ];
        sut.init(tAvailableSongs, tAvailableSongs, MockPlayable());

        final rescanned = song1Model.copyWith(lyrics: 'some lyrics');

        // act
        final changed = sut.onSongsUpdated({rescanned.path: rescanned});

        // assert
        expect(changed, isTrue);
        expect(sut.queue.first, rescanned);
        expect(sut.queueItemsStream.value.first.song.lyrics, 'some lyrics');
        expect(
          sut.availableSongsStream.value.first.song.lyrics,
          'some lyrics',
        );
      },
    );

    test(
      'should return false when no queued song is affected',
      () async {
        // arrange
        final tAvailableSongs = <QueueItem>[
          QueueItemModel(song1Model, originalIndex: 0, isAvailable: true),
        ];
        sut.init(tAvailableSongs, tAvailableSongs, MockPlayable());

        // act
        final changed = sut.onSongsUpdated({song2.path: song2});

        // assert
        expect(changed, isFalse);
      },
    );
  });

  group('removeSongs', () {
    final song1Model = SongModel(
      title: song1.title,
      album: song1.album,
      albumId: song1.albumId,
      artist: song1.artist,
      path: song1.path,
      duration: song1.duration,
      blockLevel: song1.blockLevel,
      discNumber: song1.discNumber,
      next: song1.next,
      previous: song1.previous,
      trackNumber: song1.trackNumber,
      likeCount: song1.likeCount,
      playCount: song1.playCount,
      timeAdded: song1.timeAdded,
      lastModified: DateTime(2020),
    );
    final song2Model = SongModel(
      title: song2.title,
      album: song2.album,
      albumId: song2.albumId,
      artist: song2.artist,
      path: song2.path,
      duration: song2.duration,
      blockLevel: song2.blockLevel,
      discNumber: song2.discNumber,
      next: song2.next,
      previous: song2.previous,
      trackNumber: song2.trackNumber,
      likeCount: song2.likeCount,
      playCount: song2.playCount,
      timeAdded: song2.timeAdded,
      lastModified: DateTime(2020),
    );

    test(
      'should remove the song from queue and available songs and return true',
      () async {
        // arrange
        final tQueue = <QueueItem>[
          QueueItemModel(song1Model, originalIndex: 0, isAvailable: true),
          QueueItemModel(song2Model, originalIndex: 1, isAvailable: true),
        ];
        final tAvailableSongs = <QueueItem>[
          QueueItemModel(song1Model, originalIndex: 0, isAvailable: true),
          QueueItemModel(song2Model, originalIndex: 1, isAvailable: true),
        ];
        sut.init(tQueue, tAvailableSongs, MockPlayable());

        // act
        final changed = sut.removeSongs({song1.path});

        // assert
        expect(changed, isTrue);
        expect(sut.queue, [song2Model]);
        expect(sut.availableSongs, [song2Model]);
        expect(sut.availableSongsStream.value.first.originalIndex, 0);
      },
    );

    test(
      'should return false when no queued song is affected',
      () async {
        // arrange
        final tQueue = <QueueItem>[
          QueueItemModel(song1Model, originalIndex: 0, isAvailable: true),
        ];
        sut.init(tQueue, tQueue, MockPlayable());

        // act
        final changed = sut.removeSongs({song2.path});

        // assert
        expect(changed, isFalse);
        expect(sut.queue, [song1Model]);
        expect(sut.availableSongs, [song1Model]);
      },
    );
  });

  group('addToQueue', () {
    late List<QueueItem> tQueue;
    late List<QueueItem> tAvailableSongs;

    setUp(() {
      tQueue = List<QueueItem>.generate(
        claymanSongs.length,
        (i) => QueueItem(
          claymanSongs[i],
          originalIndex: i,
          isAvailable: false,
        ),
      );
      tAvailableSongs = List<QueueItem>.generate(
        claymanSongs.length,
        (i) => QueueItem(
          claymanSongs[i],
          originalIndex: i,
          isAvailable: false,
        ),
      );
      const tPlayable = clayman;
      sut.init(tQueue, tAvailableSongs, tPlayable);
    });

    test('add one song', () {
      // arrange
      final tNewSongs = [aggressive1];

      // act
      sut.addToQueue(tNewSongs);

      // assert
      expect(sut.queue.last, tNewSongs[0]);
      // tAvailableSongs is actually modified by this
      // because DynamicQueue uses the exact list
      expect(
        sut.availableSongsStream.value.last,
        QueueItemModel(
          tNewSongs[0],
          originalIndex: tAvailableSongs.length - 1,
          isAvailable: false,
          source: QueueItemSource.added,
        ),
      );
    });

    test('add two songs', () {
      // arrange
      final tNewSongs = [aggressive1, aggressive2];

      // act
      sut.addToQueue(tNewSongs);

      // assert
      expect(sut.queue.length, tQueue.length + 2);
      expect(sut.queue.last, tNewSongs[1]);
      // tAvailableSongs is actually modified by this
      // because DynamicQueue uses the exact list
      expect(
        sut.availableSongsStream.value.last,
        QueueItemModel(
          tNewSongs[1],
          originalIndex: tAvailableSongs.length - 1,
          isAvailable: false,
          source: QueueItemSource.added,
        ),
      );
    });
  });

  group('moveQueueItem', () {
    late List<QueueItem> tQueue;

    setUp(() {
      tQueue = List<QueueItem>.generate(
        claymanSongs.length,
        (i) => QueueItem(
          claymanSongs[i],
          originalIndex: i,
          isAvailable: false,
        ),
      );
      final tAvailableSongs = List<QueueItem>.generate(
        claymanSongs.length,
        (i) => QueueItem(
          claymanSongs[i],
          originalIndex: i,
          isAvailable: false,
        ),
      );
      const tPlayable = clayman;
      sut.init(tQueue, tAvailableSongs, tPlayable);
    });

    test('0 -> 1', () {
      // arrange -> setUp

      // act
      sut.moveQueueItem(0, 1);

      // assert
      final expectedQueue = [tQueue[1]] + [tQueue[0]] + tQueue.sublist(2);
      expect(sut.queueItemsStream.value, expectedQueue);
      expect(sut.queue, expectedQueue.map((e) => e.song).toList());
    });

    test('1 -> 0', () {
      // arrange -> setUp

      // act
      sut.moveQueueItem(1, 0);

      // assert
      expect(sut.queueItemsStream.value, [tQueue[1]] + [tQueue[0]] + tQueue.sublist(2));
    });

    test('3 -> 3', () {
      // arrange -> setUp

      // act
      sut.moveQueueItem(3, 3);

      // assert
      expect(sut.queueItemsStream.value, tQueue);
    });

    test('2 -> 7', () {
      // arrange -> setUp

      // act
      sut.moveQueueItem(2, 7);

      // assert
      expect(
        sut.queueItemsStream.value,
        tQueue.sublist(0, 2) + tQueue.sublist(3, 8) + [tQueue[2]] + tQueue.sublist(8),
      );
    });

    test('0 -> queue.length - 1', () {
      // arrange -> setUp

      // act
      sut.moveQueueItem(0, tQueue.length - 1);

      // assert
      expect(sut.queueItemsStream.value, tQueue.sublist(1) + [tQueue[0]]);
    });

    test('0 -> queue.length', () {
      // arrange -> setUp

      // act & assert
      expect(() => sut.moveQueueItem(0, tQueue.length), throwsRangeError);
    });

    test('queue.length - 1 -> 0', () {
      // arrange -> setUp

      // act
      sut.moveQueueItem(tQueue.length - 1, 0);

      // assert
      expect(sut.queueItemsStream.value, [tQueue.last] + tQueue.sublist(0, tQueue.length - 1));
    });

    test('queue.length - 1 -> 1', () {
      // arrange -> setUp

      // act
      sut.moveQueueItem(tQueue.length - 1, 1);

      // assert
      expect(
        sut.queueItemsStream.value,
        [tQueue[0]] + [tQueue.last] + tQueue.sublist(1, tQueue.length - 1),
      );
    });
  });

  group('restoreQueueItems', () {
    late List<QueueItem> availableSongs;

    /// A readable snapshot of everything that has to be restored.
    List<String> describe(List<QueueItem> items) =>
        items.map((e) => '${e.song.title} ${e.originalIndex} ${e.source.name}').toList();

    setUp(() {
      // the first song is contained twice, the last three are not queued yet
      final songs = [claymanSongs[0], ...claymanSongs];
      availableSongs = List<QueueItem>.generate(
        songs.length,
        (i) => QueueItemModel(songs[i], originalIndex: i, isAvailable: i >= songs.length - 3),
      );
      sut.init(availableSongs.sublist(0, songs.length - 3), availableSongs, clayman);
    });

    test('should revert the removal of every single position', () {
      final queue = describe(sut.queueItems);
      final available = describe(sut.availableSongsStream.value);

      for (int i = 0; i < queue.length; i++) {
        final removed = sut.removeQueueIndices([i], true);
        expect(sut.queueItems.length, queue.length - 1);
        expect(sut.restoreQueueItems(removed, 0), isNotNull);
        expect(describe(sut.queueItems), queue);
        expect(describe(sut.availableSongsStream.value), available);
      }
    });

    test('should revert consecutive removals and multiple indices', () {
      final queue = describe(sut.queueItems);
      final available = describe(sut.availableSongsStream.value);

      final removed1 = sut.removeQueueIndices([1], true);
      final removed2 = sut.removeQueueIndices([0, 7, 3], true);
      final removed3 = sut.removeQueueIndices([0], true);
      sut.restoreQueueItems(removed3, 0);
      sut.restoreQueueItems(removed2, 0);
      sut.restoreQueueItems(removed1, 0);

      expect(describe(sut.queueItems), queue);
      expect(describe(sut.availableSongsStream.value), available);
    });

    test('should calculate the new current index', () {
      // before, at, and after the current item
      expect(sut.restoreQueueItems(sut.removeQueueIndices([2], true), 4), 5);
      expect(sut.restoreQueueItems(sut.removeQueueIndices([4], true), 4), 5);
      expect(sut.restoreQueueItems(sut.removeQueueIndices([5], true), 4), 4);
      expect(sut.restoreQueueItems(sut.removeQueueIndices([1, 2, 8], true), 4), 6);
    });

    test('should restore linked songs without affecting the available songs', () {
      final linked = QueueItemModel(
        aggressiveSongs[0],
        originalIndex: 3,
        source: QueueItemSource.successor,
        isAvailable: false,
      );
      sut.queueItems.insert(4, linked);
      final queue = describe(sut.queueItems);
      final available = describe(sut.availableSongsStream.value);

      final removed = sut.removeQueueIndices([4], true);
      expect(describe(sut.availableSongsStream.value), available);
      sut.restoreQueueItems(removed, 0);
      expect(describe(sut.queueItems), queue);
      expect(describe(sut.availableSongsStream.value), available);
    });

    test('should do nothing if there is a new queue', () async {
      final removed = sut.removeQueueIndices([2], true);
      await sut.generateQueue(aggressiveSongs, clayman, 0, ShuffleMode.none);
      final queue = describe(sut.queueItems);

      expect(sut.restoreQueueItems(removed, 0), isNull);
      expect(describe(sut.queueItems), queue);
    });
  });

  group('determineNewStartIndex', () {
    test('choose next song', () {
      // arrange
      const tOldStartIndex = 0;
      final tAllAvailableSongs = List<QueueItem>.generate(
        claymanSongs.length,
        (i) => QueueItem(
          claymanSongs[i],
          originalIndex: i,
          isAvailable: false,
        ),
      );

      final tFilteredAvailableSongs = tAllAvailableSongs.sublist(1);

      // act
      final newStartIndex = sut.determineNewStartIndex(
        tOldStartIndex,
        tAllAvailableSongs,
        tFilteredAvailableSongs,
      );

      // assert
      expect(newStartIndex, 0);
      expect(tFilteredAvailableSongs[newStartIndex], tAllAvailableSongs[1]);
    });

    test('choose previous song', () {
      // arrange
      const tOldStartIndex = 1;
      final tAllAvailableSongs = List<QueueItem>.generate(
        claymanSongs.length,
        (i) => QueueItem(
          claymanSongs[i],
          originalIndex: i,
          isAvailable: false,
        ),
      );

      final tFilteredAvailableSongs = [tAllAvailableSongs[0]] + tAllAvailableSongs.sublist(3);

      // act
      final newStartIndex = sut.determineNewStartIndex(
        tOldStartIndex,
        tAllAvailableSongs,
        tFilteredAvailableSongs,
      );

      // assert
      expect(newStartIndex, 0);
      expect(tFilteredAvailableSongs[newStartIndex], tAllAvailableSongs[0]);
    });

    test('choose last song', () {
      // arrange
      const tOldStartIndex = 0;
      final tAllAvailableSongs = List<QueueItem>.generate(
        claymanSongs.length,
        (i) => QueueItem(
          claymanSongs[i],
          originalIndex: i,
          isAvailable: false,
        ),
      );

      final tFilteredAvailableSongs = [tAllAvailableSongs.last];

      // act
      final newStartIndex = sut.determineNewStartIndex(
        tOldStartIndex,
        tAllAvailableSongs,
        tFilteredAvailableSongs,
      );

      // assert
      expect(newStartIndex, 0);
      expect(tFilteredAvailableSongs[newStartIndex], tAllAvailableSongs.last);
    });

    test('choose first song', () {
      // arrange
      final tAllAvailableSongs = List<QueueItem>.generate(
        claymanSongs.length,
        (i) => QueueItem(
          claymanSongs[i],
          originalIndex: i,
          isAvailable: false,
        ),
      );
      final tOldStartIndex = tAllAvailableSongs.length - 1;

      final tFilteredAvailableSongs = [tAllAvailableSongs.first];

      // act
      final newStartIndex = sut.determineNewStartIndex(
        tOldStartIndex,
        tAllAvailableSongs,
        tFilteredAvailableSongs,
      );

      // assert
      expect(newStartIndex, 0);
      expect(tFilteredAvailableSongs[newStartIndex], tAllAvailableSongs.first);
    });
  });

  group('generateQueue: ShuffleMode.none', () {
    test('play album from start', () async {
      // arrange
      final tAlbumSongs = claymanSongs;
    
      // act
      await sut.generateQueue(tAlbumSongs, clayman, 0, ShuffleMode.none);
    
      // assert
      expect(sut.queue.length, tAlbumSongs.length);
      expect(sut.queue, tAlbumSongs);
    });
  });
}
