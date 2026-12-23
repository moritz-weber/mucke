import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/domain/entities/album.dart';
import 'package:mucke/domain/entities/artist.dart';
import 'package:mucke/domain/entities/audio_player_state.dart';
import 'package:mucke/domain/entities/loop_mode.dart';
import 'package:mucke/domain/entities/playable.dart';
import 'package:mucke/domain/entities/playlist.dart';
import 'package:mucke/domain/entities/queue_item.dart';
import 'package:mucke/domain/entities/shuffle_mode.dart';
import 'package:mucke/domain/entities/smart_list.dart';
import 'package:mucke/domain/entities/song.dart';
import 'package:mucke/domain/modules/managed_queue_info.dart';
import 'package:mucke/domain/repositories/audio_player_repository.dart';
import 'package:mucke/domain/repositories/history_repository.dart';
import 'package:mucke/domain/repositories/music_data_repository.dart';
import 'package:mucke/domain/usecases/play_album.dart';
import 'package:mucke/domain/usecases/play_album_from_index.dart';
import 'package:mucke/domain/usecases/play_artist.dart';
import 'package:mucke/domain/usecases/play_playable.dart';
import 'package:mucke/domain/usecases/play_playlist.dart';
import 'package:mucke/domain/usecases/play_smart_list.dart';
import 'package:mucke/domain/usecases/play_songs.dart';
import 'package:mucke/domain/usecases/seek_to_next.dart';
import 'package:mucke/domain/usecases/set_artist_cover.dart';
import 'package:mucke/domain/usecases/set_song_blocked.dart';
import 'package:mucke/domain/usecases/shuffle_all.dart';
import 'package:mucke/l10n/localizations.dart';
import 'package:mucke/presentation/pages/artist_details_page.dart';
import 'package:mucke/presentation/pages/cover_page.dart';
import 'package:mucke/presentation/state/artist_page_store.dart';
import 'package:mucke/presentation/state/audio_store.dart';
import 'package:mucke/presentation/state/music_data_store.dart';
import 'package:mucke/presentation/state/navigation_store.dart';
import 'package:mucke/presentation/widgets/cover_sliver_appbar.dart';
import 'package:mucke/system/datasources/settings_data_source.dart';
import 'package:rxdart/rxdart.dart';

class _FakeMusicDataRepository implements MusicDataRepository {
  _FakeMusicDataRepository(this.artists);

  final BehaviorSubject<List<Artist>> artists;
  Artist? resetArtist;

  @override
  Stream<List<Artist>> get artistStream => artists;

  @override
  Stream<List<Album>> get albumStream => Stream.value(const []);

  @override
  Stream<List<Song>> get songsStream => Stream.value(const []);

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
  Stream<List<Album>> getArtistAlbumStream(Artist artist) =>
      Stream.value(const []);

  @override
  Stream<List<Song>> getArtistHighlightedSongStream(Artist artist) =>
      Stream.value(const []);

  @override
  Stream<List<Song>> getArtistSongStream(Artist artist) =>
      Stream.value(const []);

  @override
  Future<void> resetArtistCover(Artist artist) async {
    resetArtist = artist;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeManagedQueueInfo implements ManagedQueueInfo {
  @override
  List<QueueItem> get queueItems => const [];

  @override
  ValueStream<List<QueueItem>> get queueItemsStream =>
      BehaviorSubject.seeded(const []);

  @override
  ValueStream<List<QueueItem>> get availableSongsStream =>
      BehaviorSubject.seeded(const []);

  @override
  ValueStream<Playable> get playableStream => BehaviorSubject<Playable>();
}

class _FakeAudioPlayerRepository implements AudioPlayerRepository {
  @override
  ValueStream<AudioPlayerState> get stateStream =>
      BehaviorSubject.seeded(AudioPlayerState.initial());

  @override
  ValueStream<ShuffleMode> get shuffleModeStream =>
      BehaviorSubject.seeded(ShuffleMode.none);

  @override
  ValueStream<LoopMode> get loopModeStream =>
      BehaviorSubject.seeded(LoopMode.off);

  @override
  ValueStream<Playable> get playableStream => BehaviorSubject<Playable>();

  @override
  ValueStream<List<Song>> get queueStream => BehaviorSubject.seeded(const []);

  @override
  ValueStream<int?> get currentIndexStream => BehaviorSubject.seeded(null);

  @override
  ValueStream<Song?> get currentSongStream => BehaviorSubject.seeded(null);

  @override
  Stream<bool> get playingStream => Stream.value(false);

  @override
  Stream<Duration> get positionStream =>
      Stream.value(const Duration(seconds: 0));

  @override
  ManagedQueueInfo get managedQueueInfo => _FakeManagedQueueInfo();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BehaviorSubject<List<Artist>> artists;
  late _FakeMusicDataRepository musicRepository;

  setUp(() async {
    await GetIt.instance.reset();
    artists = BehaviorSubject.seeded([
      const Artist(id: 1, name: 'Original', customCover: true),
    ]);
    musicRepository = _FakeMusicDataRepository(artists);
    final getIt = GetIt.instance;
    getIt.registerSingleton<MusicDataRepository>(musicRepository);
    getIt.registerSingleton<MusicDataInfoRepository>(musicRepository);
    getIt.registerSingleton<NavigationStore>(NavigationStore());
    getIt.registerFactoryParam<ArtistPageStore, Artist, void>(
      (artist, _) => ArtistPageStore(
        artist: artist,
        musicDataInfoRepository: getIt(),
      ),
    );
    getIt.registerSingleton<SetArtistCover>(SetArtistCover(musicRepository));
    getIt.registerSingleton<SetSongsBlocked>(SetSongsBlocked(musicRepository));
    getIt.registerSingleton<MusicDataStore>(
      MusicDataStore(
        musicDataRepository: musicRepository,
        setSongBlocked: getIt(),
      ),
    );

    final audioRepository = _FakeAudioPlayerRepository();
    final playSongs =
        PlaySongs(audioRepository, musicRepository, _UnusedHistoryRepository());
    final playAlbum = PlayAlbum(audioRepository, musicRepository, playSongs);
    final playArtist = PlayArtist(audioRepository, musicRepository, playSongs);
    final playPlaylist =
        PlayPlaylist(audioRepository, musicRepository, playSongs);
    final playSmartList =
        PlaySmartList(audioRepository, musicRepository, playSongs);
    getIt.registerSingleton<AudioStore>(
      AudioStore(
        playAlbum: playAlbum,
        playAlbumFromIndex: PlayAlbumFromIndex(
          audioRepository,
          musicRepository,
          playSongs,
          _UnusedSettingsDataSource(),
        ),
        playArtist: playArtist,
        playSmartList: playSmartList,
        playPlayist: playPlaylist,
        playPlayable: PlayPlayable(
          audioRepository,
          musicRepository,
          playSongs,
          playAlbum,
          playArtist,
          playPlaylist,
          playSmartList,
        ),
        playSongs: playSongs,
        seekToNext: SeekToNext(audioRepository),
        shuffleAll: ShuffleAll(audioRepository, musicRepository, playSongs),
        audioPlayerRepository: audioRepository,
      ),
    );
  });

  tearDown(() => GetIt.instance.reset());

  testWidgets('ArtistDetailsPage updates from artistStream and opens its cover',
      (tester) async {
    const artist = Artist(id: 1, name: 'Original', customCover: true);
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: ArtistDetailsPage(artist: artist),
      ),
    );
    await tester.pump();

    expect(find.text('Original'), findsWidgets);
    expect(find.byType(CoverSliverAppBar), findsOneWidget);

    artists.add([
      const Artist(id: 1, name: 'Updated', customCover: true),
    ]);
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      GetIt.I<MusicDataStore>().artistStream.value?.single.name,
      'Updated',
    );
    expect(find.text('Updated'), findsWidgets);

    final coverAppBar = tester.widget<CoverSliverAppBar>(
      find.byType(CoverSliverAppBar),
    );
    coverAppBar.onTapCover!();
    await tester.pumpAndSettle();

    expect(find.byType(CoverPage), findsOneWidget);
    expect(find.byKey(const ValueKey('ARTIST_COVER_EDIT')), findsOneWidget);
    expect(find.byKey(const ValueKey('ARTIST_COVER_RESET')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ARTIST_COVER_RESET')));
    await tester.pump();

    expect(musicRepository.resetArtist?.name, 'Updated');
  });
}

class _UnusedHistoryRepository implements HistoryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedSettingsDataSource implements SettingsDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
