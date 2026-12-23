import 'package:crop_image/crop_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:image/image.dart' as img;
import 'package:mucke/l10n/localizations.dart';
import 'package:mucke/presentation/pages/album_cover_crop_page.dart';
import 'package:mucke/presentation/state/navigation_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await GetIt.instance.reset();
    GetIt.instance.registerSingleton<NavigationStore>(NavigationStore());
  });

  tearDown(() => GetIt.instance.reset());

  testWidgets('Square and Free control the crop aspect ratio', (tester) async {
    final image = img.Image(width: 400, height: 200);
    img.fill(image, color: img.ColorRgb8(200, 40, 40));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: AlbumCoverCropPage(imageBytes: img.encodePng(image)),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();

    final cropImage = tester.widget<CropImage>(find.byType(CropImage));
    final controller = cropImage.controller!;
    expect(controller.aspectRatio, 1.0);
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey('ALBUM_COVER_CROP_APPLY')),
          )
          .onPressed,
      isNotNull,
    );

    await tester.tap(find.text('Free'));
    await tester.pump();

    expect(controller.aspectRatio, isNull);

    await tester.tap(find.text('Square'));
    await tester.pump();

    expect(controller.aspectRatio, 1.0);
  });
}
