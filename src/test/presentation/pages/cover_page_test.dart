import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';
import 'package:mucke/presentation/pages/cover_page.dart';
import 'package:mucke/presentation/state/navigation_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await GetIt.instance.reset();
    GetIt.instance.registerSingleton<NavigationStore>(NavigationStore());
  });

  tearDown(() => GetIt.instance.reset());

  testWidgets('CoverPage shows the supplied image and runs cover actions',
      (tester) async {
    var edits = 0;
    var resets = 0;

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: CoverPage(
          title: 'Artist',
          image: const AssetImage('assets/no_cover.png'),
          customCover: true,
          onEditCover: () async => edits++,
          onResetCover: () async => resets++,
          editKey: const ValueKey('ARTIST_COVER_EDIT'),
          resetKey: const ValueKey('ARTIST_COVER_RESET'),
        ),
      ),
    );

    expect(find.text('Artist'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ARTIST_COVER_EDIT')));
    await tester.pump();
    expect(edits, 1);

    await tester.tap(find.byKey(const ValueKey('ARTIST_COVER_RESET')));
    await tester.pump();
    expect(resets, 1);
  });

  testWidgets('CoverPage hides reset when the cover is not custom',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: CoverPage(
          title: 'Artist',
          image: const AssetImage('assets/no_cover.png'),
          customCover: false,
          onEditCover: () async {},
          onResetCover: () async {},
        ),
      ),
    );

    expect(find.byKey(const ValueKey('ALBUM_COVER_RESET')), findsNothing);
    expect(find.byKey(const ValueKey('ALBUM_COVER_EDIT')), findsOneWidget);
  });

  testWidgets('CoverPage keeps the album cover keys', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: CoverPage(
          title: 'Album',
          subtitle: 'Artist',
          image: AssetImage('assets/no_cover.png'),
          customCover: true,
          onEditCover: null,
          onResetCover: null,
        ),
      ),
    );

    expect(find.text('Album'), findsOneWidget);
    expect(find.text('Artist'), findsOneWidget);
    expect(find.byKey(const ValueKey('ALBUM_COVER_EDIT')), findsNothing);
    expect(find.byKey(const ValueKey('ALBUM_COVER_RESET')), findsNothing);
  });
}
