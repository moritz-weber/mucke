import 'package:crop_image/crop_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:image/image.dart' as img;
import 'package:mucke/domain/entities/cover_crop.dart';
import 'package:mucke/l10n/localizations.dart';
import 'package:mucke/presentation/pages/artist_cover_crop_page.dart';
import 'package:mucke/presentation/state/navigation_store.dart';

class _FakeNavigationStore extends NavigationStore {
  Object? poppedResult;

  @override
  void pop<T>(BuildContext context, [T? result]) {
    poppedResult = result;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeNavigationStore navStore;

  setUp(() async {
    await GetIt.instance.reset();
    navStore = _FakeNavigationStore();
    GetIt.instance.registerSingleton<NavigationStore>(navStore);
  });

  tearDown(() => GetIt.instance.reset());

  Future<void> pumpArtistCoverCropPage(WidgetTester tester) async {
    final image = img.Image(width: 400, height: 200);
    img.fill(image, color: img.ColorRgb8(200, 40, 40));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: ArtistCoverCropPage(imageBytes: img.encodePng(image)),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();
  }

  testWidgets('Landscape and Free control the crop aspect ratio',
      (tester) async {
    await pumpArtistCoverCropPage(tester);

    final cropImage = tester.widget<CropImage>(find.byType(CropImage));
    final controller = cropImage.controller!;
    expect(controller.aspectRatio, 3 / 2);
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey('ARTIST_COVER_CROP_APPLY')),
          )
          .onPressed,
      isNotNull,
    );
    expect(find.text('Square'), findsNothing);

    await tester.tap(find.text('Free'));
    await tester.pump();

    expect(controller.aspectRatio, isNull);

    await tester.tap(find.text('Landscape'));
    await tester.pump();

    expect(controller.aspectRatio, 3 / 2);
  });

  testWidgets('No crop hides the crop editor and returns the full image',
      (tester) async {
    await pumpArtistCoverCropPage(tester);

    await tester.tap(find.text('No crop'));
    await tester.pump();

    expect(find.byType(CropImage), findsNothing);
    expect(
      tester.widget<Image>(find.byType(Image)).fit,
      BoxFit.contain,
    );

    await tester.tap(find.byKey(const ValueKey('ARTIST_COVER_CROP_APPLY')));
    await tester.pump();

    expect((navStore.poppedResult as CoverCrop).toList(), [0, 0, 1, 1]);
  });
}
