import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mucke/domain/entities/shuffle_mode.dart';
import 'package:mucke/system/datasources/drift/playlist_dao.dart';
import 'package:mucke/system/datasources/drift_database.dart';
import 'package:mucke/system/models/song_model.dart';

void main() {
  late MainDatabase database;
  late PlaylistDao sut;

  setUp(() async {
    database = MainDatabase.withQueryExecutor(NativeDatabase.memory());
    sut = database.playlistDao;

    for (final path in ['a', 'b', 'c']) {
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
  });

  tearDown(() => database.close());

  Future<List<SongModel>> songs(List<String> paths) async {
    final all = (await database.select(database.songs).get()).map(SongModel.fromDrift);
    return [for (final path in paths) all.firstWhere((e) => e.path == path)];
  }

  test('should insert a playlist with songs in the given order', () async {
    await sut.insertPlaylist('copy', 'icon', 'gradient', ShuffleMode.plus,
        songs: await songs(['c', 'a', 'b', 'a']));

    final playlist = (await sut.getPlaylists()).single;
    expect(playlist.name, 'copy');
    expect(playlist.shuffleMode, ShuffleMode.plus);
    expect((await sut.getPlaylistSongs(playlist)).map((e) => e.path), ['c', 'a', 'b', 'a']);
  });

  test('should not change the original when editing the copy', () async {
    await sut.insertPlaylist('original', 'icon', 'gradient', null, songs: await songs(['a', 'b']));
    final original = (await sut.getPlaylists()).single;

    await sut.insertPlaylist('copy', 'icon', 'gradient', null,
        songs: await sut.getPlaylistSongs(original));
    final copy = (await sut.getPlaylists()).last;
    await sut.moveEntry(copy.id, 0, 1);
    await sut.addSongsToPlaylist(copy, await songs(['c']));

    expect((await sut.getPlaylistSongs(original)).map((e) => e.path), ['a', 'b']);
    expect((await sut.getPlaylistSongs(copy)).map((e) => e.path), ['b', 'a', 'c']);
  });

  test('should still insert an empty playlist', () async {
    await sut.insertPlaylist('empty', 'icon', 'gradient', null);

    final playlist = (await sut.getPlaylists()).single;
    expect(await sut.getPlaylistSongs(playlist), isEmpty);
  });
}
