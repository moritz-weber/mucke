import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mucke/system/datasources/audio_player_data_source_impl.dart';
import 'package:mucke/system/models/song_model.dart';
import 'package:rxdart/rxdart.dart';

/// Behaves like the real player when its audio sources change: The new sequence is broadcast with
/// the old index first, the new index follows as soon as the platform has processed the change.
class FakeAudioPlayer extends Fake implements AudioPlayer {
  final BehaviorSubject<int?> _index = BehaviorSubject.seeded(null);

  @override
  final List<AudioSource> audioSources = [];

  AudioSource get currentSource => audioSources[_index.value!];

  Future<void> _change(int? newIndex) async {
    _index.add(audioSources.isEmpty ? null : min(_index.value ?? 0, audioSources.length - 1));
    await Future<void>.delayed(const Duration(milliseconds: 1));
    if (newIndex != _index.value) _index.add(newIndex);
    await Future<void>.delayed(Duration.zero);
  }

  @override
  int? get currentIndex => _index.value;
  @override
  Stream<int?> get currentIndexStream => _index.stream;
  @override
  Stream<PlaybackEvent> get playbackEventStream => const Stream.empty();
  @override
  Stream<bool> get playingStream => const Stream.empty();
  @override
  Stream<Duration?> get durationStream => const Stream.empty();
  @override
  Stream<Duration> createPositionStream({
    int steps = 800,
    Duration minPeriod = Duration.zero,
    Duration maxPeriod = Duration.zero,
  }) =>
      const Stream.empty();

  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> audioSources, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
    ShuffleOrder? shuffleOrder,
  }) async {
    this.audioSources
      ..clear()
      ..addAll(audioSources);
    _index.add(initialIndex);
    return null;
  }

  @override
  Future<void> addAudioSource(AudioSource audioSource) => addAudioSources([audioSource]);

  @override
  Future<void> addAudioSources(List<AudioSource> audioSources) =>
      insertAudioSources(this.audioSources.length, audioSources);

  @override
  Future<void> insertAudioSource(int index, AudioSource audioSource) =>
      insertAudioSources(index, [audioSource]);

  @override
  Future<void> insertAudioSources(int index, List<AudioSource> audioSources) {
    final current = this.audioSources.isEmpty ? null : currentSource;
    this.audioSources.insertAll(index, audioSources);
    return _change(current == null ? 0 : this.audioSources.indexOf(current));
  }

  @override
  Future<void> removeAudioSourceAt(int index) => removeAudioSourceRange(index, index + 1);

  @override
  Future<void> removeAudioSourceRange(int start, int end) {
    final current = currentSource;
    // the next song gets played, if the current one is removed
    final next = audioSources.skip(end).firstOrNull;
    audioSources.removeRange(start, end);
    if (audioSources.isEmpty) return _change(null);
    int newIndex = audioSources.indexOf(current);
    if (newIndex < 0) newIndex = next == null ? audioSources.length - 1 : audioSources.indexOf(next);
    return _change(newIndex);
  }
}

void main() {
  final songs = List.generate(
    20,
    (i) => SongModel(
      title: '$i',
      album: '',
      albumId: 0,
      artist: '',
      path: '/$i.mp3',
      duration: const Duration(minutes: 3),
      blockLevel: 0,
      likeCount: 0,
      playCount: 0,
      discNumber: 1,
      trackNumber: i,
      next: false,
      previous: false,
      timeAdded: DateTime(2020),
      lastModified: DateTime(2020),
    ),
  );

  String path(AudioSource source) => (source as UriAudioSource).uri.path;

  /// Remove songs, undo this, and make sure that the data source agrees with the player.
  Future<void> removeAndRestore(int current, List<int> indices) async {
    final player = FakeAudioPlayer();
    final sut = AudioPlayerDataSourceImpl(player);

    Future<void> verify(List<SongModel> queue, String step) async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final reason = '$step - current: $current, indices: $indices';
      final index = sut.currentIndexStream.value;
      expect(queue[index].path, path(player.currentSource), reason: reason);
      if (index + 1 < queue.length) {
        final next = player.audioSources[player.currentIndex! + 1];
        expect(path(next), queue[index + 1].path, reason: reason);
      }
    }

    await sut.loadQueue(queue: List.of(songs), initialIndex: current);
    await verify(songs, 'load');

    await sut.removeQueueIndices(indices);
    await verify(
      [
        for (int i = 0; i < songs.length; i++)
          if (!indices.contains(i)) songs[i],
      ],
      'remove',
    );

    final source = player.currentSource;
    final index = songs.indexWhere((e) => e.path == path(source));
    await sut.replaceQueueAroundIndex(
      index: sut.currentIndexStream.value,
      before: songs.sublist(0, index),
      after: songs.sublist(index + 1),
    );
    await verify(songs, 'restore');
    expect(player.currentSource, source);
  }

  test('should report the correct index after removing and restoring songs', () async {
    final offsets = [
      for (int i = 0; i < songs.length; i++) [i],
      [0, 1],
      [1, 2],
      [1, 2, 3],
      [2, 5, 18, 19],
      [17, 18, 19],
    ];
    await Future.wait([
      for (int current = 0; current < songs.length; current++)
        for (final o in offsets)
          removeAndRestore(current, o.map((i) => (current + i) % songs.length).toList()),
    ]);
  });
}
