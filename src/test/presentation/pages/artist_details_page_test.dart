import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/domain/entities/album.dart';
import 'package:mucke/domain/entities/artist.dart';
import 'package:mucke/domain/entities/playlist.dart';
import 'package:mucke/domain/entities/shuffle_mode.dart';
import 'package:mucke/domain/entities/smart_list.dart';
import 'package:mucke/domain/entities/song.dart';
import 'package:mucke/domain/repositories/music_data_repository.dart';
import 'package:mucke/domain/usecases/set_song_blocked.dart';
import 'package:mucke/l10n/localizations.dart';
import 'package:mucke/presentation/pages/artist_details_page.dart';
import 'package:mucke/presentation/state/artist_page_store.dart';
import 'package:mucke/presentation/state/audio_store.dart';
import 'package:mucke/presentation/state/music_data_store.dart';
import 'package:mucke/presentation/state/navigation_store.dart';
import 'package:mucke/presentation/widgets/play_shuffle_button.dart';
import 'package:rxdart/rxdart.dart';

const _artist = Artist(id: 1, name: 'Artist', coverPath: '/artist.jpg');

class _FakeMusicDataRepository implements MusicDataRepository {
  _FakeMusicDataRepository(this.songs);

  final List<Song> songs;

  @override
  Stream<List<Artist>> get artistStream => Stream.value(const [_artist]);

  @override
  Stream<List<Song>> get songsStream => Stream.value(songs);

  @override
  Stream<List<Album>> get albumStream => Stream.value(const []);

  @override
  Stream<List<Playlist>> get playlistsStream => Stream.value(const []);

  @override
  Stream<List<SmartList>> get smartListsStream => Stream.value(const []);

  @override
  ValueStream<int?> get numFileStream => BehaviorSubject.seeded(null);

  @override
  ValueStream<int?> get progressStream => BehaviorSubject.seeded(null);

  @override
  ValueStream<Album?> get albumOfDayStream => BehaviorSubject.seeded(null);

  @override
  ValueStream<Artist?> get artistOfDayStream => BehaviorSubject.seeded(null);

  @override
  Stream<List<Album>> getArtistAlbumStream(Artist artist) => Stream.value([
        const Album(id: 1, title: 'Album 1', artist: 'Artist'),
        const Album(id: 2, title: 'Album 2', artist: 'Artist'),
      ]);

  @override
  Stream<List<Song>> getArtistSongStream(Artist artist) => Stream.value(songs);

  @override
  Stream<List<Song>> getArtistHighlightedSongStream(Artist artist) =>
      Stream.value(songs.take(1).toList());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAudioStore implements AudioStore {
  Artist? playedArtist;
  ShuffleMode? playedShuffleMode;

  @override
  Future<void> playArtist(Artist artist, ShuffleMode? shuffleMode) async {
    playedArtist = artist;
    playedShuffleMode = shuffleMode;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Song _song(int index) => Song(
      album: 'Album',
      albumId: 1,
      artist: 'Artist',
      blockLevel: 0,
      duration: Duration(minutes: index),
      path: '/song/$index',
      title: 'Song $index',
      likeCount: 0,
      playCount: 0,
      discNumber: 1,
      trackNumber: index,
      next: false,
      previous: false,
      timeAdded: DateTime(2026),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => GetIt.instance.reset());
  tearDown(() => GetIt.instance.reset());

  testWidgets('artist controls show full counts and play with shuffle',
      (tester) async {
    final getIt = GetIt.instance;
    final repository = _FakeMusicDataRepository(
      List.generate(7, _song),
    );
    final audioStore = _FakeAudioStore();

    getIt.registerSingleton<MusicDataRepository>(repository);
    getIt.registerSingleton<AudioStore>(audioStore);
    getIt.registerSingleton<NavigationStore>(NavigationStore());
    getIt.registerSingleton<MusicDataStore>(
      MusicDataStore(
        musicDataRepository: repository,
        setSongBlocked: SetSongsBlocked(repository),
      ),
    );
    getIt.registerFactoryParam<ArtistPageStore, Artist, void>(
      (artist, _) => ArtistPageStore(
        artist: artist,
        musicDataInfoRepository: getIt(),
      ),
    );
    getIt.registerSingleton<MusicDataInfoRepository>(repository);

    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: ArtistDetailsPage(artist: _artist),
      ),
    );
    await tester.pump();

    expect(find.text('2 Albums • 7 songs • 21:00'), findsOneWidget);
    expect(find.text('ZUFALLSWIEDERGABE'), findsNothing);

    final button = tester.widget<PlayShuffleButton>(
      find.byType(PlayShuffleButton),
    );
    expect(button.size, 56);
    expect(button.shuffleMode, ShuffleMode.plus);

    await tester.tap(find.byType(PlayShuffleButton));
    expect(audioStore.playedArtist, _artist);
    expect(audioStore.playedShuffleMode, ShuffleMode.plus);
  });
}
