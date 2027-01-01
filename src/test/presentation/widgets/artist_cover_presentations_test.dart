import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mockito/mockito.dart' as mockito;
import 'package:mucke/domain/entities/album.dart';
import 'package:mucke/domain/entities/artist.dart';
import 'package:mucke/domain/entities/playlist.dart';
import 'package:mucke/domain/entities/shuffle_mode.dart';
import 'package:mucke/domain/entities/smart_list.dart';
import 'package:mucke/domain/entities/song.dart';
import 'package:mucke/domain/repositories/music_data_repository.dart';
import 'package:mucke/domain/usecases/set_song_blocked.dart';
import 'package:mucke/l10n/localizations.dart';
import 'package:mucke/presentation/home_widgets/widgets/artist_of_day_widget.dart';
import 'package:mucke/presentation/pages/search_page.dart';
import 'package:mucke/presentation/pages/smart_lists_artists_page.dart';
import 'package:mucke/presentation/state/audio_store.dart';
import 'package:mucke/presentation/state/music_data_store.dart';
import 'package:mucke/presentation/state/navigation_store.dart';
import 'package:mucke/presentation/state/search_page_store.dart';
import 'package:mucke/presentation/state/smart_list_form_store.dart';
import 'package:mucke/presentation/utils.dart';
import 'package:mucke/presentation/widgets/artist_cover.dart';
import 'package:rxdart/rxdart.dart';

class _FakeMusicDataRepository implements MusicDataRepository {
  _FakeMusicDataRepository({Artist? artistOfDay})
      : _artistOfDay = BehaviorSubject<Artist?>.seeded(artistOfDay);

  final BehaviorSubject<Artist?> _artistOfDay;

  @override
  Stream<List<Artist>> get artistStream => Stream.value(const [_artist]);

  @override
  ValueStream<Artist?> get artistOfDayStream => _artistOfDay;

  @override
  Stream<List<Song>> get songsStream => Stream.value(const []);

  @override
  Stream<List<Album>> get albumStream => Stream.value(const []);

  @override
  Stream<List<Playlist>> get playlistsStream => Stream.value(const []);

  @override
  Stream<List<SmartList>> get smartListsStream => Stream.value(const []);

  @override
  ValueStream<int?> get numFileStream => BehaviorSubject<int?>.seeded(null);

  @override
  ValueStream<int?> get progressStream => BehaviorSubject<int?>.seeded(null);

  @override
  ValueStream<Album?> get albumOfDayStream =>
      BehaviorSubject<Album?>.seeded(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMusicDataInfoRepository implements MusicDataInfoRepository {
  @override
  Stream<Map<String, Song>> get songUpdateStream =>
      Stream.value(const <String, Song>{});

  @override
  Future<List<Artist>> searchArtists(String searchText, {int? limit}) async =>
      const [_artist];

  @override
  Future<List<Album>> searchAlbums(String searchText, {int? limit}) async =>
      const [];

  @override
  Future<List<Song>> searchSongs(String searchText, {int? limit}) async =>
      const [];

  @override
  Future<List<SmartList>> searchSmartLists(String searchText,
          {int? limit}) async =>
      const [];

  @override
  Future<List<Playlist>> searchPlaylists(String searchText,
          {int? limit}) async =>
      const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAudioStore extends mockito.Mock implements AudioStore {}

const _artist = Artist(id: 1, name: 'Artist', coverPath: '/artist.jpg');

MaterialApp _app(Widget home) => MaterialApp(
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      home: home,
    );

MusicDataStore _musicDataStore({Artist? artistOfDay}) {
  final repository = _FakeMusicDataRepository(artistOfDay: artistOfDay);
  return MusicDataStore(
    musicDataRepository: repository,
    setSongBlocked: SetSongsBlocked(repository),
  );
}

SearchPageStore _searchStore() =>
    SearchPageStore(musicDataInfoRepository: _FakeMusicDataInfoRepository());

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => GetIt.instance.reset());
  tearDown(() => GetIt.instance.reset());

  testWidgets('SmartListArtistsPage uses ArtistCover for artist tiles',
      (tester) async {
    final repository = _FakeMusicDataRepository();
    final formStore = SmartListFormStore(musicDataRepository: repository);
    GetIt.instance.registerSingleton<NavigationStore>(NavigationStore());
    GetIt.instance.registerSingleton<MusicDataStore>(_musicDataStore());

    await tester.pumpWidget(
      _app(SmartListArtistsPage(formStore: formStore)),
    );
    await tester.pump();

    final cover = tester.widget<ArtistCover>(find.byType(ArtistCover));
    expect(cover.size, 40);
    expect(cover.coverPath, _artist.coverPath);
  });

  testWidgets('SearchPage uses ArtistCover for artist results', (tester) async {
    GetIt.instance.registerSingleton<SearchPageStore>(_searchStore());
    GetIt.instance.registerSingleton<AudioStore>(_FakeAudioStore());
    GetIt.instance.registerSingleton<NavigationStore>(NavigationStore());

    await tester.pumpWidget(_app(const SearchPage()));
    await tester.enterText(find.byType(TextField), 'Artist');
    await tester.pumpAndSettle();

    final cover = tester.widget<ArtistCover>(find.byType(ArtistCover));
    expect(cover.size, 56);
    expect(cover.coverPath, _artist.coverPath);
  });

  testWidgets('ArtistOfDayWidget uses ArtistCover', (tester) async {
    GetIt.instance.registerSingleton<MusicDataStore>(
      _musicDataStore(artistOfDay: _artist),
    );
    GetIt.instance.registerSingleton<AudioStore>(_FakeAudioStore());
    GetIt.instance.registerSingleton<NavigationStore>(NavigationStore());

    await tester.pumpWidget(
      _app(const ArtistOfDayWidget(shuffleMode: ShuffleMode.none)),
    );
    await tester.pump();

    final cover = tester.widget<ArtistCover>(find.byType(ArtistCover));
    expect(cover.size, 100);
    expect(cover.coverPath, _artist.coverPath);
  });

  testWidgets('createPlayableCover uses ArtistCover for artists',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: createPlayableCover(_artist, 56)),
    );

    final cover = tester.widget<ArtistCover>(find.byType(ArtistCover));
    expect(cover.size, 56);
    expect(cover.coverPath, _artist.coverPath);
  });
}
