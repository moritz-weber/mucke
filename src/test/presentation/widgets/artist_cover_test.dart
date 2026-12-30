import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:image/image.dart' as img;
import 'package:mucke/domain/entities/album.dart';
import 'package:mucke/domain/entities/artist.dart';
import 'package:mucke/domain/entities/playlist.dart';
import 'package:mucke/domain/entities/smart_list.dart';
import 'package:mucke/domain/entities/song.dart';
import 'package:mucke/domain/repositories/music_data_repository.dart';
import 'package:mucke/domain/usecases/set_song_blocked.dart';
import 'package:mucke/presentation/pages/artists_page.dart';
import 'package:mucke/presentation/state/music_data_store.dart';
import 'package:mucke/presentation/state/navigation_store.dart';
import 'package:mucke/presentation/utils.dart';
import 'package:mucke/presentation/widgets/artist_cover.dart';
import 'package:mucke/presentation/widgets/artist_header.dart' as artist_header;
import 'package:mucke/presentation/widgets/artist_header_simple.dart';
import 'package:mucke/presentation/widgets/play_shuffle_button.dart';
import 'package:mucke/presentation/widgets/playlist_cover.dart';
import 'package:path/path.dart' as p;
import 'package:rxdart/rxdart.dart';

class _FakeMusicDataRepository implements MusicDataRepository {
  _FakeMusicDataRepository(this.artists);

  final List<Artist> artists;

  @override
  Stream<List<Artist>> get artistStream => BehaviorSubject.seeded(artists);

  @override
  Stream<List<Song>> get songsStream => Stream.value(const []);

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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('mucke_artist_cover_test');
  });

  tearDown(() async {
    tempDir.deleteSync(recursive: true);
    await GetIt.instance.reset();
  });

  test('getArtistImage returns a file image for an existing cover', () {
    final cover = File(p.join(tempDir.path, 'artist.jpg'))
      ..writeAsBytesSync(img.encodePng(img.Image(width: 2, height: 2)));

    final image = getArtistImage(cover.path);

    expect(image, isA<FileImage>());
    expect((image as FileImage).file.path, cover.path);
  });

  test('getArtistImage falls back to the asset for missing covers', () {
    expect(getArtistImage(null), isA<AssetImage>());
    expect(
      getArtistImage(p.join(tempDir.path, 'missing.jpg')),
      isA<AssetImage>(),
    );
  });

  testWidgets('ArtistCover shows the circular placeholder without a cover', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ArtistCover(size: 56),
      ),
    );

    final playlistCover = tester.widget<PlaylistCover>(
      find.byType(PlaylistCover),
    );
    expect(playlistCover.size, 56);
    expect(playlistCover.circle, isTrue);
    expect(playlistCover.icon, Icons.person_rounded);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('ArtistCover shows an existing image in a circle',
      (tester) async {
    final cover = File(p.join(tempDir.path, 'artist.jpg'))
      ..writeAsBytesSync(img.encodePng(img.Image(width: 2, height: 2)));

    await tester.pumpWidget(
      MaterialApp(
        home: ArtistCover(size: 56, coverPath: cover.path),
      ),
    );
    await tester.pump();

    final sizedBox = tester.widget<SizedBox>(
      find.descendant(
        of: find.byType(ArtistCover),
        matching: find.byType(SizedBox),
      ),
    );
    expect(sizedBox.width, 56);
    expect(sizedBox.height, 56);
    expect(find.byType(ClipOval), findsOneWidget);
    expect(
      tester.widget<Image>(find.byType(Image)).image,
      isA<FileImage>(),
    );
    expect(find.byType(PlaylistCover), findsNothing);
  });

  testWidgets('ArtistHeader uses a 2:1 image and adds 48 header height',
      (tester) async {
    GetIt.instance.registerSingleton<NavigationStore>(NavigationStore());
    const artist = Artist(id: 1, name: 'Artist', coverPath: '/artist.jpg');

    for (final width in [360.0, 480.0]) {
      const topPadding = 24.0;
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: topPadding);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                artist_header.ArtistHeader(
                  artist: artist,
                  info: 'Info',
                  onPlay: () {},
                ),
              ],
            ),
          ),
        ),
      );

      final appBar = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
      final settings = tester.widget<FlexibleSpaceBarSettings>(
        find.byType(FlexibleSpaceBarSettings),
      );
      final cover = tester.widget<artist_header.ArtistCover>(
        find.byType(artist_header.ArtistCover),
      );
      final coverSize = tester.getSize(find.byType(artist_header.ArtistCover));
      final imageContainer = tester.widget<Positioned>(
        find.descendant(
          of: find.byType(FlexibleSpaceBar),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Positioned && widget.height == width / 2 + topPadding,
          ),
        ),
      );
      expect(appBar.expandedHeight, width / 2 + 48);
      expect(coverSize.height, width / 2 + topPadding);
      expect(cover.topPadding, topPadding);
      expect(imageContainer.height, width / 2 + topPadding);
      expect(settings.maxExtent, width / 2 + 48 + topPadding);
      expect(settings.currentExtent, settings.maxExtent);
    }
  });

  testWidgets('ArtistHeaderSimple keeps its smaller height and play action',
      (tester) async {
    GetIt.instance.registerSingleton<NavigationStore>(NavigationStore());
    var played = false;
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            controller: scrollController,
            slivers: [
              ArtistHeaderSimple(
                artist: const Artist(
                  id: 1,
                  name: 'Nahko & Medicine for the People',
                ),
                info: 'Info',
                onPlay: () => played = true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.widget<SliverAppBar>(find.byType(SliverAppBar)).expandedHeight,
      176,
    );
    expect(find.text('Info'), findsOneWidget);
    final titleRect =
        tester.getRect(find.text('Nahko & Medicine for the People'));
    final infoRect = tester.getRect(find.text('Info'));
    expect(titleRect.bottom, lessThanOrEqualTo(infoRect.top));

    await tester.tap(find.byType(PlayShuffleButton));
    expect(played, isTrue);

    scrollController.jumpTo(500);
    await tester.pump();
    expect(find.text('Nahko & Medicine for the People'), findsOneWidget);
    expect(
        tester
            .widget<Text>(find.text('Nahko & Medicine for the People'))
            .maxLines,
        1);
  });

  testWidgets('ArtistsPage uses ArtistCover for artist list tiles',
      (tester) async {
    const artist = Artist(id: 1, name: 'Artist');
    final repository = _FakeMusicDataRepository([artist]);
    final getIt = GetIt.instance;
    await getIt.reset();
    getIt.registerSingleton<MusicDataRepository>(repository);
    getIt.registerSingleton<NavigationStore>(NavigationStore());
    getIt.registerSingleton<MusicDataStore>(
      MusicDataStore(
        musicDataRepository: repository,
        setSongBlocked: SetSongsBlocked(repository),
      ),
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ArtistsPage()),
      ),
    );
    await tester.pump();

    final artistCover = tester.widget<ArtistCover>(find.byType(ArtistCover));
    expect(artistCover.size, 56);
    expect(artistCover.coverPath, isNull);
    expect(find.text('Artist'), findsOneWidget);
  });
}
