import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mucke/domain/entities/removed_entries.dart';
import 'package:mucke/system/datasources/drift/playlist_dao.dart';
import 'package:mucke/system/datasources/drift_database.dart';
import 'package:mucke/system/models/playlist_model.dart';

void main() {
  late MainDatabase database;
  late PlaylistDao sut;

  setUp(() async {
    database = MainDatabase.withQueryExecutor(NativeDatabase.memory());
    sut = database.playlistDao;

    for (final path in ['a', 'b', 'c', 'd', 'x']) {
      await database.into(database.songs).insert(
            SongsCompanion.insert(
              title: path,
              albumTitle: '',
              albumId: 0,
              artist: '',
              path: path,
              duration: 0,
              discNumber: 1,
              trackNumber: 1,
              lastModified: DateTime(2020),
            ),
          );
    }
    await sut.insertPlaylist('first', 'icon', 'gradient', null);
    await sut.insertPlaylist('second', 'icon', 'gradient', null);
  });

  tearDown(() => database.close());

  Future<PlaylistModel> playlist(int id) async =>
      (await sut.getPlaylists()).firstWhere((e) => e.id == id);

  Future<void> setSongs(int playlistId, List<String> paths) async {
    for (int i = 0; i < paths.length; i++) {
      await database.into(database.playlistEntries).insert(
            PlaylistEntriesCompanion(
              playlistId: Value(playlistId),
              songPath: Value(paths[i]),
              position: Value(i),
            ),
          );
    }
  }

  /// The songs of the playlist; also makes sure that the positions have no gaps or duplicates.
  Future<String> songs(int playlistId) async {
    final entries = (await database.select(database.playlistEntries).get())
        .where((e) => e.playlistId == playlistId)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    expect(entries.map((e) => e.position), List.generate(entries.length, (i) => i));

    final result = (await sut.getPlaylistSongs(await playlist(playlistId))).map((e) => e.path);
    return result.join();
  }

  test('should restore every single position', () async {
    await setSongs(1, ['a', 'b', 'c', 'd']);
    await setSongs(2, ['x', 'x', 'x', 'x']);
    const without = ['bcd', 'acd', 'abd', 'abc'];

    for (int i = 0; i < 4; i++) {
      final removed = await sut.removeIndices(1, [i]);
      expect(await songs(1), without[i]);
      expect(await sut.restoreEntries(1, removed), true);
      expect(await songs(1), 'abcd');
    }
    expect(await songs(2), 'xxxx');
  });

  test('should only remove and restore the selected one of duplicate songs', () async {
    await setSongs(1, ['a', 'b', 'a', 'a', 'c']);
    final removed = await sut.removeIndices(1, [2]);
    expect(await songs(1), 'abac');
    await sut.restoreEntries(1, removed);
    expect(await songs(1), 'abaac');
  });

  test('should undo consecutive removals one after the other', () async {
    await setSongs(1, ['a', 'b', 'a', 'c', 'd']);
    final removals = <List<RemovedPlaylistEntry>>[];
    for (final index in [2, 0, 1, 1]) {
      removals.add(await sut.removeIndices(1, [index]));
    }
    expect(await songs(1), 'b');

    final expected = ['bd', 'bcd', 'abcd', 'abacd'];
    for (int i = 0; i < 4; i++) {
      await sut.restoreEntries(1, removals.removeLast());
      expect(await songs(1), expected[i]);
    }
  });

  test('should remove and restore multiple entries at once', () async {
    await setSongs(1, ['a', 'b', 'a', 'c', 'd']);
    final removed = await sut.removeIndices(1, [4, 0, 2, 3]);
    expect(await songs(1), 'b');
    await sut.restoreEntries(1, removed);
    expect(await songs(1), 'abacd');
  });

  test('should append the entry if the playlist has become shorter', () async {
    await setSongs(1, ['a', 'b', 'c']);
    final removed = await sut.removeIndices(1, [2]);
    await sut.removeIndices(1, [0, 1]);
    await sut.restoreEntries(1, removed);
    expect(await songs(1), 'c');
  });

  test('should not restore entries of a removed playlist', () async {
    await setSongs(1, ['a', 'b']);
    final removed = await sut.removeIndices(1, [0]);
    await sut.removePlaylist(await playlist(1));
    expect(await sut.restoreEntries(1, removed), false);
    expect(await database.select(database.playlistEntries).get(), isEmpty);
  });
}
