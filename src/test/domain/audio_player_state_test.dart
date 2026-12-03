import 'package:flutter_test/flutter_test.dart';
import 'package:mucke/domain/entities/audio_player_state.dart';
import 'package:mucke/domain/entities/loop_mode.dart';
import 'package:mucke/domain/entities/queue_item.dart';
import 'package:mucke/domain/entities/shuffle_mode.dart';
import 'package:mucke/domain/entities/song.dart';

import '../test_songs.dart';

void main() {
  test('derives the current queue item and song from one snapshot', () {
    final queue = [
      QueueItem(song1, originalIndex: 0, isAvailable: true),
      QueueItem(song2, originalIndex: 1, isAvailable: true),
    ];

    final state = AudioPlayerState(
      queue: queue,
      currentIndex: 1,
      shuffleMode: ShuffleMode.none,
      loopMode: LoopMode.off,
      playable: null,
      revision: 1,
    );

    expect(state.currentQueueItem, queue[1]);
    expect(state.currentSong, song2);
  });

  test('invalid indices do not expose a torn current song', () {
    final state = AudioPlayerState(
      queue: [QueueItem(song1, originalIndex: 0, isAvailable: true)],
      currentIndex: 1,
      shuffleMode: ShuffleMode.none,
      loopMode: LoopMode.off,
      playable: null,
      revision: 1,
    );

    expect(state.currentQueueItem, isNull);
    expect(state.currentSong, isNull);
  });

  test('revision does not affect structural equality', () {
    final queue = [QueueItem(song1, originalIndex: 0, isAvailable: true)];
    AudioPlayerState state(int revision) => AudioPlayerState(
          queue: queue,
          currentIndex: 0,
          shuffleMode: ShuffleMode.none,
          loopMode: LoopMode.off,
          playable: null,
          revision: revision,
        );

    expect(state(1), state(2));
  });

  test('a song attribute change changes equality', () {
    final likedSong = Song(
      album: song1.album,
      albumId: song1.albumId,
      artist: song1.artist,
      blockLevel: song1.blockLevel,
      duration: song1.duration,
      path: song1.path,
      title: song1.title,
      likeCount: song1.likeCount + 1,
      playCount: song1.playCount,
      discNumber: song1.discNumber,
      next: song1.next,
      previous: song1.previous,
      timeAdded: song1.timeAdded,
      trackNumber: song1.trackNumber,
    );

    AudioPlayerState state(Song song) => AudioPlayerState(
          queue: [QueueItem(song, originalIndex: 0, isAvailable: true)],
          currentIndex: 0,
          shuffleMode: ShuffleMode.none,
          loopMode: LoopMode.off,
          playable: null,
          revision: 1,
        );

    expect(state(song1), isNot(state(likedSong)));
    expect(state(song1), state(song1));
  });

  test('a queue item metadata change changes equality', () {
    AudioPlayerState state(bool isAvailable) => AudioPlayerState(
          queue: [QueueItem(song1, originalIndex: 0, isAvailable: isAvailable)],
          currentIndex: 0,
          shuffleMode: ShuffleMode.none,
          loopMode: LoopMode.off,
          playable: null,
          revision: 1,
        );

    expect(state(true), isNot(state(false)));
  });
  test('a lyrics change changes equality', () {
    AudioPlayerState state(Song song) => AudioPlayerState(
          queue: [QueueItem(song, originalIndex: 0, isAvailable: true)],
          currentIndex: 0,
          shuffleMode: ShuffleMode.none,
          loopMode: LoopMode.off,
          playable: null,
          revision: 1,
        );

    expect(state(song1), isNot(state(song1WithLyrics)));
  });

  test('a cover change changes equality', () {
    AudioPlayerState state(Song song) => AudioPlayerState(
          queue: [QueueItem(song, originalIndex: 0, isAvailable: true)],
          currentIndex: 0,
          shuffleMode: ShuffleMode.none,
          loopMode: LoopMode.off,
          playable: null,
          revision: 1,
        );

    expect(state(song1), isNot(state(song1WithCover)));
  });
}
