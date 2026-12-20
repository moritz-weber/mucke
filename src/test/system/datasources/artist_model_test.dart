import 'dart:io';
import 'dart:ui';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mucke/system/datasources/drift_database.dart';
import 'package:mucke/system/models/artist_model.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MainDatabase db;
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('mucke_artist_model_test');
    db = MainDatabase.withQueryExecutor(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
    tempDir.deleteSync(recursive: true);
  });

  test('artist cover fields round-trip through the database', () async {
    const artist = ArtistModel(
      id: 1,
      name: 'Artist',
      coverPath: '/covers/artist.jpg',
      color: Color(0xff112233),
      customCover: true,
    );

    await db.musicDataDao.insertArtists([artist]);
    final storedArtist = (await db.musicDataDao.getArtists()).single;

    expect(storedArtist.id, artist.id);
    expect(storedArtist.name, artist.name);
    expect(storedArtist.coverPath, artist.coverPath);
    expect(storedArtist.color, artist.color);
    expect(storedArtist.customCover, isTrue);
  });

  test('artists without cover data keep nullable and default values', () async {
    await db.musicDataDao.insertArtists([
      const ArtistModel(id: 1, name: 'Artist'),
    ]);

    final storedArtist = (await db.musicDataDao.getArtists()).single;

    expect(storedArtist.coverPath, isNull);
    expect(storedArtist.color, isNull);
    expect(storedArtist.customCover, isFalse);
  });

  test('migration from schema 22 preserves artists and adds cover columns',
      () async {
    await db.close();
    final databaseFile = File('${tempDir.path}/db.sqlite');
    final legacyDb = sqlite3.sqlite3.open(databaseFile.path);
    legacyDb.execute(
      'CREATE TABLE artists (name TEXT NOT NULL, id INTEGER NOT NULL PRIMARY KEY)',
    );
    legacyDb.execute("INSERT INTO artists (name, id) VALUES ('Artist', 1)");
    legacyDb.execute('PRAGMA user_version = 22');
    legacyDb.close();
    db = MainDatabase.withQueryExecutor(NativeDatabase(databaseFile));

    final storedArtist = (await db.musicDataDao.getArtists()).single;

    expect(db.schemaVersion, 23);
    expect(storedArtist.id, 1);
    expect(storedArtist.name, 'Artist');
    expect(storedArtist.coverPath, isNull);
    expect(storedArtist.color, isNull);
    expect(storedArtist.customCover, isFalse);
  });
}
