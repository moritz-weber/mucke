import 'package:flutter_test/flutter_test.dart';
import 'package:mucke/domain/entities/app_data.dart';
import 'package:mucke/domain/repositories/import_export_repository.dart';
import 'package:mucke/domain/repositories/init_repository.dart';
import 'package:mucke/presentation/state/import_store.dart';

class _FakeImportExportRepository implements ImportExportRepository {
  int coverImports = 0;

  @override
  Future<void> importCustomCovers() async {
    coverImports++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeInitRepository implements InitRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('ImportStore counts and imports album and artist covers together', () async {
    final repository = _FakeImportExportRepository();
    final store = ImportStore(
      importExportRepository: repository,
      initRepository: _FakeInitRepository(),
    );
    store.appData = AppData(
      appVersion: '1.0.0',
      buildNumber: 1,
      dbVersion: 23,
      albums: {
        '1': {'customCover': true, 'coverFile': 'covers/custom_1.jpg'},
      },
      artists: {
        '2': {'customCover': true, 'coverFile': 'covers/custom_artist_2.jpg'},
        '3': {'customCover': true, 'coverFile': 'covers/custom_artist_3.jpg'},
      },
    );

    expect(store.customCoverCount, 3);

    await store.importCustomCovers();

    expect(repository.coverImports, 1);
    expect(store.importedCovers, isTrue);
  });
}
