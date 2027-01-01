import 'dart:math';

import 'package:drift/drift.dart';
import 'package:rxdart/rxdart.dart';

import '../../../domain/entities/playable.dart';
import '../../../domain/entities/removed_entries.dart';
import '../../../domain/entities/shuffle_mode.dart';
import '../../../domain/entities/smart_list.dart' as sl;
import '../../models/playlist_model.dart';
import '../../models/smart_list_model.dart';
import '../../models/song_model.dart';
import '../drift_database.dart';
import '../playlist_data_source.dart';

part 'playlist_dao.g.dart';

@DriftAccessor(tables: [
  Albums,
  Artists,
  Songs,
  Playlists,
  PlaylistEntries,
  SmartLists,
  SmartListArtists,
  HistoryEntries
])
class PlaylistDao extends DatabaseAccessor<MainDatabase>
    with _$PlaylistDaoMixin
    implements PlaylistDataSource {
  PlaylistDao(MainDatabase db) : super(db);

  @override
  Future<void> addSongsToPlaylist(PlaylistModel playlist, List<SongModel> songs) async {
    final plSongs =
        await (select(playlistEntries)..where((tbl) => tbl.playlistId.equals(playlist.id))).get();

    final songCount = plSongs.length;

    int i = 0;
    final entries = <PlaylistEntriesCompanion>[];

    for (final s in songs) {
      entries.add(PlaylistEntriesCompanion(
        playlistId: Value(playlist.id),
        songPath: Value(s.path),
        position: Value(songCount + i),
      ));
      i++;
    }

    await (update(playlists)..where((tbl) => tbl.id.equals(playlist.id)))
        .write(PlaylistsCompanion(timeChanged: Value(DateTime.now())));

    await batch((batch) {
      batch.insertAll(playlistEntries, entries);
    });
  }

  @override
  Stream<PlaylistModel> getPlaylistStream(int playlistId) {
    return (select(playlists)
          ..where((tbl) => tbl.id.equals(playlistId))
          ..limit(1))
        .watchSingle()
        .map((event) => PlaylistModel.fromDrift(event));
  }

  @override
  Future<void> insertPlaylist(
    String name,
    String iconString,
    String gradientString,
    ShuffleMode? shuffleMode, {
    List<SongModel> songs = const [],
  }) async {
    await transaction(() async {
      final playlistId = await into(playlists).insert(
        PlaylistsCompanion(
          name: Value(name),
          icon: Value(iconString),
          gradient: Value(gradientString),
          shuffleMode: Value(shuffleMode?.toString()),
        ),
      );

      await batch((batch) {
        batch.insertAll(playlistEntries, [
          for (int i = 0; i < songs.length; i++)
            PlaylistEntriesCompanion(
              playlistId: Value(playlistId),
              songPath: Value(songs[i].path),
              position: Value(i),
            ),
        ]);
      });
    });
  }

  @override
  Stream<List<PlaylistModel>> get playlistsStream {
    return select(playlists)
        .watch()
        .map((driftPlaylists) => driftPlaylists.map((e) => PlaylistModel.fromDrift(e)).toList());
  }

  @override
  Stream<List<SongModel>> getPlaylistSongStream(PlaylistModel playlist) {
    return (select(playlistEntries)
          ..where((tbl) => tbl.playlistId.equals(playlist.id))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .join(
      [innerJoin(songs, songs.path.equalsExp(playlistEntries.songPath))],
    ).watch().map((driftSongList) =>
        driftSongList.map((driftSong) => SongModel.fromDrift(driftSong.readTable(songs))).toList());
  }

  @override
  Future<void> removePlaylist(PlaylistModel playlist) async {
    await (delete(playlists)..where((tbl) => tbl.id.equals(playlist.id))).go();
    await (delete(playlistEntries)..where((tbl) => tbl.playlistId.equals(playlist.id))).go();
    await (delete(historyEntries)
          ..where((tbl) =>
              tbl.type.equals(PlayableType.playlist.toString()) &
              tbl.identifier.equals(playlist.id.toString())))
        .go();
  }

  @override
  Future<void> updatePlaylist(PlaylistModel playlist) async {
    await (update(playlists)..where((tbl) => tbl.id.equals(playlist.id)))
        .write(playlist.toCompanion());
  }

  @override
  Future<void> moveEntry(int playlistId, int oldIndex, int newIndex) async {
    if (oldIndex != newIndex) {
      transaction(() async {
        await (update(playlistEntries)
              ..where((tbl) => tbl.position.equals(oldIndex) & tbl.playlistId.equals(playlistId)))
            .write(const PlaylistEntriesCompanion(position: Value(-1)));
        if (oldIndex < newIndex) {
          for (int i = oldIndex + 1; i <= newIndex; i++) {
            await (update(playlistEntries)
                  ..where((tbl) => tbl.position.equals(i) & tbl.playlistId.equals(playlistId)))
                .write(PlaylistEntriesCompanion(position: Value(i - 1)));
          }
        } else {
          for (int i = oldIndex - 1; i >= newIndex; i--) {
            await (update(playlistEntries)
                  ..where((tbl) => tbl.position.equals(i) & tbl.playlistId.equals(playlistId)))
                .write(PlaylistEntriesCompanion(position: Value(i + 1)));
          }
        }
        await (update(playlistEntries)
              ..where((tbl) => tbl.position.equals(-1) & tbl.playlistId.equals(playlistId)))
            .write(PlaylistEntriesCompanion(position: Value(newIndex)));

        await (update(playlists)..where((tbl) => tbl.id.equals(playlistId)))
            .write(PlaylistsCompanion(timeChanged: Value(DateTime.now())));
      });
    }
  }

  @override
  Future<List<RemovedPlaylistEntry>> removeIndices(int playlistId, List<int> indices) {
    return transaction(() async {
      final removed = <RemovedPlaylistEntry>[];

      // descending order, so that the remaining indices stay valid
      final sortedIndices = indices.toSet().toList()..sort((a, b) => b.compareTo(a));
      for (final index in sortedIndices) {
        final entries = await (select(playlistEntries)
              ..where((tbl) => tbl.position.equals(index) & tbl.playlistId.equals(playlistId)))
            .get();
        if (entries.isEmpty) continue;

        await (delete(playlistEntries)
              ..where((tbl) => tbl.position.equals(index) & tbl.playlistId.equals(playlistId)))
            .go();
        await _shiftEntries(playlistId, from: index + 1, offset: -1);
        for (final entry in entries) {
          removed.add(RemovedPlaylistEntry(songPath: entry.songPath, position: index));
        }
      }

      if (removed.isNotEmpty) await _updateTimeChanged(playlistId);
      return removed;
    });
  }

  @override
  Future<bool> restoreEntries(int playlistId, List<RemovedPlaylistEntry> entries) {
    return transaction(() async {
      final playlist =
          await (select(playlists)..where((tbl) => tbl.id.equals(playlistId))).getSingleOrNull();
      if (playlist == null) return false;

      int count =
          (await (select(playlistEntries)..where((tbl) => tbl.playlistId.equals(playlistId))).get())
              .length;

      // ascending order, so that every entry ends up at its original position
      final sortedEntries = entries.toList()..sort((a, b) => a.position.compareTo(b.position));
      for (final entry in sortedEntries) {
        // the playlist might have gotten shorter in the meantime
        final position = min(entry.position, count);
        await _shiftEntries(playlistId, from: position, offset: 1);
        await into(playlistEntries).insert(
          PlaylistEntriesCompanion(
            playlistId: Value(playlistId),
            songPath: Value(entry.songPath),
            position: Value(position),
          ),
        );
        count++;
      }

      await _updateTimeChanged(playlistId);
      return true;
    });
  }

  /// Move all entries at position [from] and after by [offset].
  Future<void> _shiftEntries(int playlistId, {required int from, required int offset}) async {
    await (update(playlistEntries)
          ..where((tbl) =>
              tbl.position.isBiggerOrEqualValue(from) & tbl.playlistId.equals(playlistId)))
        .write(PlaylistEntriesCompanion.custom(
      position: playlistEntries.position + Constant(offset),
    ));
  }

  Future<void> _updateTimeChanged(int playlistId) async {
    await (update(playlists)..where((tbl) => tbl.id.equals(playlistId)))
        .write(PlaylistsCompanion(timeChanged: Value(DateTime.now())));
  }

  @override
  Future<void> insertSmartList(
    String name,
    sl.Filter filter,
    sl.OrderBy orderBy,
    String iconString,
    String gradientString,
    ShuffleMode? shuffleMode,
  ) async {
    final orderCriteria = orderBy.orderCriteria.join(',');
    final orderDirections = orderBy.orderDirections.join(',');

    final id = await into(smartLists).insert(
      SmartListsCompanion(
        name: Value(name),
        shuffleMode: Value(shuffleMode?.toString()),
        excludeArtists: Value(filter.excludeArtists),
        minPlayCount: Value(filter.minPlayCount),
        maxPlayCount: Value(filter.maxPlayCount),
        minLikeCount: Value(filter.minLikeCount),
        maxLikeCount: Value(filter.maxLikeCount),
        minYear: Value(filter.minYear),
        maxYear: Value(filter.maxYear),
        blockLevel: Value(filter.blockLevel),
        limit: Value(filter.limit),
        orderCriteria: Value(orderCriteria),
        orderDirections: Value(orderDirections),
        icon: Value(iconString),
        gradient: Value(gradientString),
      ),
    );
    // filter.artists has to be set when inserting
    for (final a in filter.artists!) {
      await into(smartListArtists).insert(
        SmartListArtistsCompanion(smartListId: Value(id), artistName: Value(a.name)),
      );
    }
  }

  @override
  Future<void> removeSmartList(SmartListModel smartListModel) async {
    await (delete(smartLists)..where((tbl) => tbl.id.equals(smartListModel.id))).go();
    await (delete(smartListArtists)..where((tbl) => tbl.smartListId.equals(smartListModel.id)))
        .go();
    await (delete(historyEntries)
          ..where((tbl) =>
              tbl.type.equals(PlayableType.playlist.toString()) &
              tbl.identifier.equals(smartListModel.id.toString())))
        .go();
  }

  @override
  Stream<List<SmartListModel>> get smartListsStream {
    final slStream = select(smartLists).watch();

    final slArtistStream = select(smartListArtists).join(
      [innerJoin(artists, artists.name.equalsExp(smartListArtists.artistName))],
    ).watch();

    return Rx.combineLatest2<List<DriftSmartList>, List<TypedResult>, List<SmartListModel>>(
      slStream,
      slArtistStream,
      (a, b) {
        return a.map((sl) {
          final driftArtists =
              b.where((element) => element.readTable(smartListArtists).smartListId == sl.id)
                  .map((e) => e.readTable(artists))
                  .toList();
          return SmartListModel.fromDrift(sl, driftArtists);
        }).toList();
      },
    );
  }

  @override
  Stream<SmartListModel> getSmartListStream(int smartListId) {
    final slStream = (select(smartLists)
          ..where((tbl) => tbl.id.equals(smartListId))
          ..limit(1))
        .watchSingle();

    final slArtistStream =
        (select(smartListArtists)..where((tbl) => tbl.smartListId.equals(smartListId))).join(
      [innerJoin(artists, artists.name.equalsExp(smartListArtists.artistName))],
    ).watch();

    return Rx.combineLatest2<DriftSmartList, List<TypedResult>, SmartListModel>(
      slStream,
      slArtistStream,
      (a, b) {
        final driftArtists = b.map((e) => e.readTable(artists)).toList();
        return SmartListModel.fromDrift(a, driftArtists);
      },
    );
  }

  @override
  Future<void> updateSmartList(SmartListModel smartListModel) async {
    transaction(() async {
      await (update(smartLists)..where((tbl) => tbl.id.equals(smartListModel.id)))
          .write(smartListModel.toCompanion());

      await (delete(smartListArtists)..where((tbl) => tbl.smartListId.equals(smartListModel.id)))
          .go();

      // filter.artists has to be set when updating!
      for (final a in smartListModel.filter.artists!) {
        await into(smartListArtists).insert(
          SmartListArtistsCompanion(
            smartListId: Value(smartListModel.id),
            artistName: Value(a.name),
          ),
        );
      }
    });
  }

  @override
  Stream<List<SongModel>> getSmartListSongStream(SmartListModel smartList) {
    SimpleSelectStatement<$SongsTable, DriftSong> query = select(songs);

    final filter = smartList.filter;
    query = query..where((tbl) => tbl.likeCount.isBiggerOrEqualValue(filter.minLikeCount));
    query = query..where((tbl) => tbl.likeCount.isSmallerOrEqualValue(filter.maxLikeCount));

    if (filter.minPlayCount != null)
      query = query..where((tbl) => tbl.playCount.isBiggerOrEqualValue(filter.minPlayCount!));
    if (filter.maxPlayCount != null)
      query = query..where((tbl) => tbl.playCount.isSmallerOrEqualValue(filter.maxPlayCount!));

    if (filter.minYear != null)
      query = query..where((tbl) => tbl.year.isBiggerOrEqualValue(filter.minYear!));
    if (filter.maxYear != null)
      query = query..where((tbl) => tbl.year.isSmallerOrEqualValue(filter.maxYear!));

    query = query..where((tbl) => tbl.blockLevel.isSmallerOrEqualValue(filter.blockLevel));

    // when requesting the actual songs, the smartlist needs to be complete -> artists set
    if (filter.artists!.isNotEmpty) {
      if (filter.excludeArtists)
        query = query..where((tbl) => tbl.artist.isNotIn(filter.artists!.map((e) => e.name)));
      else
        query = query..where((tbl) => tbl.artist.isIn(filter.artists!.map((e) => e.name)));
    }

    if (filter.limit != null) query = query..limit(filter.limit!);

    final orderingTerms = _generateOrderingTerms(smartList.orderBy);

    query = query..orderBy(orderingTerms);

    return query.watch().map((driftSongList) =>
        driftSongList.map((driftSong) => SongModel.fromDrift(driftSong)).toList());
  }

  @override
  Future<List<PlaylistModel>> searchPlaylists(String searchText, {int? limit}) async {
    final List<PlaylistModel> result = await (select(playlists)
          ..where((tbl) => tbl.name.regexp(searchText, dotAll: true, caseSensitive: false)))
        .get()
        .then(
          (driftList) =>
              driftList.map((driftPlaylist) => PlaylistModel.fromDrift(driftPlaylist)).toList(),
        );

    if (limit != null) {
      if (limit < 0) return [];
      return result.take(limit).toList();
    }
    return result;
  }

  @override
  Future<List<SmartListModel>> searchSmartLists(String searchText, {int? limit}) async {
    final slArtists = await select(smartListArtists).join(
      [innerJoin(artists, artists.name.equalsExp(smartListArtists.artistName))],
    ).get();

    final List<SmartListModel> result = await (select(smartLists)
          ..where((tbl) => tbl.name.regexp(searchText, dotAll: true, caseSensitive: false)))
        .get()
        .then(
      (driftList) {
        return driftList.map((driftSmartList) {
          final driftArtists = slArtists.where((element) =>
                  element.readTable(smartListArtists).smartListId == driftSmartList.id)
              .map((e) => e.readTable(artists))
              .toList();
          return SmartListModel.fromDrift(driftSmartList, driftArtists);
        }).toList();
      },
    );

    if (limit != null) {
      if (limit < 0) return [];
      return result.take(limit).toList();
    }
    return result;
  }

  @override
  Future<void> removeBlockedSongs(List<String> paths) async {
    final Map<int, List<int>> playlistIndexMap = {};

    // gather the playlist entries to remove
    for (final path in paths) {
      final entries =
          await (select(playlistEntries)..where((tbl) => tbl.songPath.equals(path))).get();
      for (final entry in entries) {
        if (playlistIndexMap.containsKey(entry.playlistId)) {
          playlistIndexMap[entry.playlistId]!.add(entry.position);
        } else {
          playlistIndexMap[entry.playlistId] = [entry.position];
        }
      }
    }

    for (final playlistId in playlistIndexMap.keys) {
      final indices = List<int>.from(playlistIndexMap[playlistId]!);
      indices.sort();

      final entries =
          await (select(playlistEntries)..where((tbl) => tbl.playlistId.equals(playlistId))).get();

      int removedCount = 0;

      transaction(() async {
        for (final index
            in List.generate(entries.length - indices.first, (i) => i + indices.first)) {
          if (indices.isNotEmpty && index == indices.first) {
            // remove the entry
            await (delete(playlistEntries)
                  ..where((tbl) => tbl.position.equals(index) & tbl.playlistId.equals(playlistId)))
                .go();
            removedCount += 1;
            indices.removeAt(0);
          } else {
            // adapt entry position
            await (update(playlistEntries)
                  ..where((tbl) => tbl.position.equals(index) & tbl.playlistId.equals(playlistId)))
                .write(PlaylistEntriesCompanion(position: Value(index - removedCount)));
          }

          await (update(playlists)..where((tbl) => tbl.id.equals(playlistId)))
              .write(PlaylistsCompanion(timeChanged: Value(DateTime.now())));
        }
      });
    }
  }

  @override
  Future<List<SongModel>> getPlaylistSongs(PlaylistModel playlist) async {
    return await (select(playlistEntries)
          ..where((tbl) => tbl.playlistId.equals(playlist.id))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .join(
      [innerJoin(songs, songs.path.equalsExp(playlistEntries.songPath))],
    ).get().then((driftSongList) =>
        driftSongList.map((driftSong) => SongModel.fromDrift(driftSong.readTable(songs))).toList());
  }

  @override
  Future<List<PlaylistModel>> getPlaylists() async {
    return await select(playlists).get().then(
          (driftPlaylists) => driftPlaylists.map((e) => PlaylistModel.fromDrift(e)).toList(),
        );
  }

  @override
  Future<List<SmartListModel>> getSmartlists() async {
    final sls = await select(smartLists).get();

    final slArtists = await select(smartListArtists).join(
      [innerJoin(artists, artists.name.equalsExp(smartListArtists.artistName))],
    ).get();

    return sls.map((sl) {
      final driftArtists =
          slArtists.where((element) => element.readTable(smartListArtists).smartListId == sl.id)
              .map((e) => e.readTable(artists))
              .toList();
      return SmartListModel.fromDrift(sl, driftArtists);
    }).toList();
  }

  @override
  Future<void> importPlaylist(Map<String, dynamic> playlistData, Map<String, Map> songData) async {
    final playlistId = await into(playlists).insert(
      PlaylistsCompanion(
        name: Value(playlistData['name'] as String),
        icon: Value(playlistData['iconString'] as String),
        gradient: Value(playlistData['gradientString'] as String),
        shuffleMode: Value(playlistData['shuffleMode']?.toString()),
        timeChanged: Value(DateTime.fromMillisecondsSinceEpoch(playlistData['timeChanged'] as int)),
        timeCreated: Value(DateTime.fromMillisecondsSinceEpoch(playlistData['timeCreated'] as int)),
        timeLastPlayed:
            Value(DateTime.fromMillisecondsSinceEpoch(playlistData['timeLastPlayed'] as int)),
      ),
    );

    final paths = <String>[];
    for (final String importPath in (playlistData['SONGS'] as List).map((e) => e as String)) {
      final metadata = songData[importPath];

      if (metadata == null) continue;

      final foundSongs = await (select(songs)
            ..where((tbl) =>
                tbl.title.equals(metadata['title'] as String) &
                tbl.albumTitle.equals(metadata['album'] as String) &
                tbl.artist.equals(metadata['artist'] as String)))
          .get();

      if (foundSongs.isEmpty) continue;

      paths.add(foundSongs.first.path);
    }

    final entries = <PlaylistEntriesCompanion>[];

    int i = 0;
    for (final p in paths) {
      entries.add(PlaylistEntriesCompanion(
        playlistId: Value(playlistId),
        songPath: Value(p),
        position: Value(i),
      ));
      i++;
    }

    await (update(playlists)..where((tbl) => tbl.id.equals(playlistId)))
        .write(PlaylistsCompanion(timeChanged: Value(DateTime.now())));

    await batch((batch) {
      batch.insertAll(playlistEntries, entries);
    });
  }

  @override
  Future<void> importSmartlist(
      Map<String, dynamic> smartlistData, Map<String, Map> artistData) async {
    // artistData: ID -> name
    final artistIDs = smartlistData['filter']['artists'] as List;
    final artistList = <String>[];

    // add artists that are found in the db to the list
    for (final artistID in artistIDs) {
      final name = artistData[artistID.toString()]!['name'] as String;
      (select(artists)..where((tbl) => tbl.name.equals(name))).getSingleOrNull().then((value) {
        if (value != null) artistList.add(name);
      });
    }

    final orderCriteria = (smartlistData['orderBy']['orderCriteria'] as List).join(',');
    final orderDirections = (smartlistData['orderBy']['orderDirections'] as List).join(',');

    final id = await into(smartLists).insert(
      SmartListsCompanion(
        name: Value(smartlistData['name'] as String),
        shuffleMode: Value(smartlistData['shuffleMode'] as String?),
        excludeArtists: Value(smartlistData['filter']['excludeArtists'] as bool),
        minPlayCount: Value(smartlistData['filter']['minPlayCount'] as int?),
        maxPlayCount: Value(smartlistData['filter']['maxPlayCount'] as int?),
        minLikeCount: Value(smartlistData['filter']['minLikeCount'] as int),
        maxLikeCount: Value(smartlistData['filter']['maxLikeCount'] as int),
        minYear: Value(smartlistData['filter']['minYear'] as int?),
        maxYear: Value(smartlistData['filter']['maxYear'] as int?),
        blockLevel: Value(smartlistData['filter']['blockLevel'] as int),
        limit: Value(smartlistData['filter']['limit'] as int?),
        orderCriteria: Value(orderCriteria),
        orderDirections: Value(orderDirections),
        icon: Value(smartlistData['iconString'] as String),
        gradient: Value(smartlistData['gradientString'] as String),
      ),
    );
    // filter.artists has to be set when inserting
    for (final a in artistList) {
      await into(smartListArtists).insert(
        SmartListArtistsCompanion(smartListId: Value(id), artistName: Value(a)),
      );
    }
  }
}

List<OrderingTerm Function($SongsTable)> _generateOrderingTerms(sl.OrderBy orderBy) {
  final orderingTerms = <OrderingTerm Function($SongsTable)>[];

  int i = 0;
  while (i < orderBy.orderCriteria.length) {
    final OrderingMode mode = orderBy.orderDirections[i].toDrift();
    switch (orderBy.orderCriteria[i]) {
      case sl.OrderCriterion.artistName:
        orderingTerms.add(
          ($SongsTable t) => OrderingTerm(
            expression: t.artist,
            mode: mode,
          ),
        );
        break;
      case sl.OrderCriterion.likeCount:
        orderingTerms.add(
          ($SongsTable t) => OrderingTerm(
            expression: t.likeCount,
            mode: mode,
          ),
        );
        break;
      case sl.OrderCriterion.playCount:
        orderingTerms.add(
          ($SongsTable t) => OrderingTerm(
            expression: t.playCount,
            mode: mode,
          ),
        );
        break;
      case sl.OrderCriterion.songTitle:
        orderingTerms.add(
          ($SongsTable t) => OrderingTerm(
            expression: t.title,
            mode: mode,
          ),
        );
        break;
      case sl.OrderCriterion.timeAdded:
        orderingTerms.add(
          ($SongsTable t) => OrderingTerm(
            expression: t.timeAdded,
            mode: mode,
          ),
        );
        break;
      case sl.OrderCriterion.year:
        orderingTerms.add(
          ($SongsTable t) => OrderingTerm(
            expression: t.year,
            mode: mode,
          ),
        );
        break;
    }
    i++;
  }

  return orderingTerms;
}
