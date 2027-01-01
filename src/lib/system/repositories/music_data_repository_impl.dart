import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:rxdart/rxdart.dart';
import 'package:string_similarity/string_similarity.dart';

import '../../constants.dart';
import '../../domain/entities/album.dart';
import '../../domain/entities/artist.dart';
import '../../domain/entities/cover_crop.dart';
import '../../domain/entities/custom_list.dart';
import '../../domain/entities/enums.dart';
import '../../domain/entities/home_widgets/playlists.dart';
import '../../domain/entities/playlist.dart';
import '../../domain/entities/removed_entries.dart';
import '../../domain/entities/scan_result.dart';
import '../../domain/entities/shuffle_mode.dart';
import '../../domain/entities/smart_list.dart';
import '../../domain/entities/song.dart';
import '../../domain/repositories/music_data_repository.dart';
import '../datasources/local_music_fetcher.dart';
import '../datasources/music_data_source_contract.dart';
import '../datasources/playlist_data_source.dart';
import '../models/album_model.dart';
import '../models/artist_model.dart';
import '../models/playlist_model.dart';
import '../models/smart_list_model.dart';
import '../models/song_model.dart';
import '../utils.dart';

class MusicDataRepositoryImpl implements MusicDataRepository {
  MusicDataRepositoryImpl(
    this._localMusicFetcher,
    this._musicDataSource,
    this._playlistDataSource,
  ) {
    _musicDataSource.songStream.listen((event) => _songSubject.add(event));
    _getAlbumOfDay().then((value) => _albumOfDaySubject.add(value));
    _getArtistOfDay().then((value) => _artistOfDaySubject.add(value));
    _minuteStream.listen((_) => _updateHighlightStreams());
    _musicDataSource.blockedFilesStream.listen(_blockedFilesSubject.add);
  }

  final LocalMusicFetcher _localMusicFetcher;
  final MusicDataSource _musicDataSource;
  final PlaylistDataSource _playlistDataSource;

  final BehaviorSubject<Map<String, Song>> _songUpdateSubject = BehaviorSubject();
  final BehaviorSubject<Map<String, Song>> _songScanUpdateSubject = BehaviorSubject();
  final BehaviorSubject<List<String>> _songRemovalSubject = BehaviorSubject();
  final BehaviorSubject<List<Song>> _songSubject = BehaviorSubject();
  final Stream _minuteStream = Stream.periodic(const Duration(minutes: 1));
  final BehaviorSubject<Album?> _albumOfDaySubject = BehaviorSubject();
  final BehaviorSubject<Artist?> _artistOfDaySubject = BehaviorSubject();
  final BehaviorSubject<Set<String>> _blockedFilesSubject = BehaviorSubject();

  static final _log = Logger('MusicDataRepositoryImpl');

  static const Duration _customCoverCleanupDelay = Duration(seconds: 10);
  static const String _customCoverPrefix = 'custom_';

  @override
  Stream<Map<String, Song>> get songUpdateStream => _songUpdateSubject.stream;

  @override
  Stream<Map<String, Song>> get songScanUpdateStream => _songScanUpdateSubject.stream;

  @override
  ValueStream<Album?> get albumOfDayStream => _albumOfDaySubject.stream;

  @override
  ValueStream<Artist?> get artistOfDayStream => _artistOfDaySubject.stream;

  @override
  Future<Song> getSongByPath(String path) async {
    // this method is only called from upper layers
    // they should have no reason to access paths that are not in the database
    return (await _musicDataSource.getSongByPath(path))!;
  }

  @override
  Stream<List<Song>> get songsStream => _songSubject.stream;

  @override
  Stream<List<Album>> get albumStream => _musicDataSource.albumStream;

  @override
  Stream<List<Artist>> get artistStream => _musicDataSource.artistStream;

  @override
  ValueStream<Set<String>> get blockedFilesStream => _blockedFilesSubject.stream;

  @override
  Stream<List<String>> get songRemovalStream => _songRemovalSubject.stream;

  @override
  Stream<List<Song>> getAlbumSongStream(Album album) => _musicDataSource
      .getAlbumSongStream(album as AlbumModel)
      .map((songs) => _sortAlbumSongs(songs));

  @override
  Stream<List<Song>> getArtistSongStream(Artist artist) =>
      _musicDataSource.getArtistSongStream(artist as ArtistModel);

  @override
  Stream<List<Song>> getArtistHighlightedSongStream(Artist artist) {
    return _musicDataSource
        .getArtistSongStream(artist as ArtistModel)
        .map((event) => _sortHighlightedSongs(event));
  }

  @override
  Stream<List<Album>> getArtistAlbumStream(Artist artist) => _musicDataSource
      .getArtistAlbumStream(artist as ArtistModel)
      .map((albums) => _sortArtistAlbums(albums));

  @override
  Stream<List<Song>> getPlaylistSongStream(Playlist playlist) =>
      _playlistDataSource.getPlaylistSongStream(playlist as PlaylistModel);

  @override
  Stream<List<Song>> getSmartListSongStream(SmartList smartList) =>
      _playlistDataSource.getSmartListSongStream(smartList as SmartListModel);

  @override
  Future<ScanResult> updateDatabase({bool force = false}) async {
    _log.fine('updateDatabase called');

    final localMusic = await _localMusicFetcher.getLocalMusic(force: force);

    final artists = localMusic.artists;
    final albums = localMusic.albums;
    final songs = localMusic.songs;

    _log.fine('Artists found: ${artists.length}');
    _log.fine('Albums found: ${albums.length}');
    _log.fine('Songs found: ${songs.length}');

    if (artists.isNotEmpty || albums.isNotEmpty || songs.isNotEmpty) {
      await _updateArtists(artists);
      await _updateAlbums(albums);
      final removedPaths = await _musicDataSource.insertSongs(songs);
      await _musicDataSource.cleanupDatabase();

      // Notify the player layer with the scanned rows, so queued songs pick up
      // scanner-written changes.
      final scanned = {
        for (final song in songs) song.path: song as Song,
      };
      if (scanned.isNotEmpty) _songScanUpdateSubject.add(scanned);

      // Songs whose files disappeared are already deleted from the database at
      // this point; notify the player to remove them from the queue if needed.
      if (removedPaths.isNotEmpty) _songRemovalSubject.add(removedPaths);
    }

    _log.fine('updateDatabase finished');

    _updateHighlightStreams();

    return localMusic.toScanResult();
  }

  Future<void> _updateArtists(List<ArtistModel> artists) async {
    await _musicDataSource.deleteAllArtists();
    await _musicDataSource.insertArtists(artists);
  }

  Future<void> _updateAlbums(List<AlbumModel> albums) async {
    await _musicDataSource.deleteAllAlbums();
    await _musicDataSource.insertAlbums(albums);
  }

  @override
  Future<void> setAlbumCover(
    Album album,
    Uint8List imageBytes, {
    CoverCrop? crop,
    int? color,
  }) async {
    final (imagePath, accentColor) = await _storeCustomCover(
      (timestamp) => customAlbumCoverPath(album.id, timestamp),
      imageBytes,
      crop: crop,
      color: color,
    );
    await _applyAlbumCover(
      album,
      albumArtPath: imagePath,
      color: accentColor,
      customCover: true,
    );
    // to prevent UI glitches, we delete the old cover later
    _scheduleCustomCoverCleanup();
  }

  @override
  Future<void> resetAlbumCover(Album album) async {
    final defaultCoverPath = await defaultAlbumCoverPath(album.id);
    final color = defaultCoverPath == null ? null : await _accentColorFor(defaultCoverPath);
    await _applyAlbumCover(
      album,
      albumArtPath: defaultCoverPath,
      color: color,
      customCover: false,
    );
    // to prevent UI glitches, we delete the old cover later
    _scheduleCustomCoverCleanup();
  }

  @override
  Future<void> setArtistCover(
    Artist artist,
    Uint8List imageBytes, {
    CoverCrop? crop,
    int? color,
  }) async {
    final (imagePath, accentColor) = await _storeCustomCover(
      (timestamp) => customArtistCoverPath(artist.id, timestamp),
      imageBytes,
      crop: crop,
      color: color,
    );
    await _applyArtistCover(
      artist,
      coverPath: imagePath,
      color: accentColor,
      customCover: true,
    );
    // to prevent UI glitches, we delete the old cover later
    _scheduleCustomCoverCleanup();
  }

  @override
  Future<void> resetArtistCover(Artist artist) async {
    final defaultCoverPath = await defaultArtistCoverPath(artist.id);
    final color = defaultCoverPath == null ? null : await _accentColorFor(defaultCoverPath);
    await _applyArtistCover(
      artist,
      coverPath: defaultCoverPath,
      color: color,
      customCover: false,
    );
    // to prevent UI glitches, we delete the old cover later
    _scheduleCustomCoverCleanup();
  }

  @override
  Future<void> cleanupCustomCovers() => _deleteUnreferencedCustomCovers();

  /// Decode, crop, downscale and store the cover image.
  ///
  /// If no [crop] is provided, the full image is resized without changing its
  /// aspect ratio. Returns the stored path and the supplied or derived color.
  Future<(String, Color)> _storeCustomCover(
    Future<String> Function(DateTime timestamp) coverPath,
    Uint8List imageBytes, {
    CoverCrop? crop,
    int? color,
  }) async {
    // compute heavy -> offload to background isolate
    final processed = await compute(
      _processCoverImage,
      (imageBytes, crop?.toList()),
    );

    // A timestamp is necessary for Flutter to identify the change.
    final imagePath = await coverPath(DateTime.now());
    final file = File(imagePath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(processed.jpegBytes);
    return (file.path, Color(color ?? processed.accentColor));
  }

  /// Delete custom cover files that are not referenced by the database.
  Future<void> _deleteUnreferencedCustomCovers() async {
    final dir = await coversDirectory();
    if (!dir.existsSync()) return;

    final referenced = {
      for (final album in await _musicDataSource.getAlbums())
        if (album.albumArtPath != null) album.albumArtPath!,
      for (final song in await _musicDataSource.getSongs())
        if (song.albumArtPath != null) song.albumArtPath!,
      for (final artist in await _musicDataSource.getArtists())
        if (artist.coverPath != null) artist.coverPath!,
    };
    final snapshotTime = DateTime.now();

    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      if (!p.basename(entity.path).startsWith(_customCoverPrefix)) continue;
      if (referenced.contains(entity.path)) continue;
      // A cover written after the snapshot may have replaced a now-deleted
      // database entry; keep it so a concurrent edit is never undone.
      if (entity.lastModifiedSync().isAfter(snapshotTime)) continue;
      try {
        await entity.delete();
      } catch (e) {
        _log.warning('Could not delete stale custom cover ${entity.path}: $e');
      }
    }
  }

  /// Run the custom cover cleanup once shortly after the current work.
  void _scheduleCustomCoverCleanup() {
    Future.delayed(_customCoverCleanupDelay, () async {
      try {
        await _deleteUnreferencedCustomCovers();
      } catch (e) {
        _log.warning('Custom cover cleanup failed: $e');
      }
    });
  }

  Future<void> _applyAlbumCover(
    Album album, {
    required String? albumArtPath,
    required Color? color,
    required bool customCover,
  }) async {
    final albumModel = album as AlbumModel;
    final songs = await _musicDataSource.getAlbumSongStream(albumModel).first;
    final updatedSongs = [
      for (final song in songs) song.withCover(albumArtPath: albumArtPath, color: color),
    ];

    _songUpdateSubject.add({for (final s in updatedSongs) s.path: s});
    await _musicDataSource.updateAlbumCover(
      albumModel,
      albumArtPath: albumArtPath,
      color: color,
      customCover: customCover,
    );

    // refresh home widgets to update any widgets potentially showing an old cover
    _updateHighlightStreams();
  }

  Future<void> _applyArtistCover(
    Artist artist, {
    required String? coverPath,
    required Color? color,
    required bool customCover,
  }) async {
    await _musicDataSource.updateArtistCover(
      artist as ArtistModel,
      coverPath: coverPath,
      color: color,
      customCover: customCover,
    );

    // refresh home widgets to update any widgets potentially showing an old cover
    _updateHighlightStreams();
  }

  Future<Color?> _accentColorFor(String imagePath) async {
    final bytes = await File(imagePath).readAsBytes();
    final argb = await compute(accentColorOfImage, bytes);
    return argb == null ? null : Color(argb);
  }

  @override
  Future<void> setSongsBlockLevel(List<Song> songs, int blockLevel) async {
    final changedSongs = songs.where((e) => e.blockLevel != blockLevel);
    final newSongs =
        changedSongs.map((e) => (e as SongModel).copyWith(blockLevel: blockLevel)).toList();
    _songUpdateSubject.add({for (final s in newSongs) s.path: s});
    await _musicDataSource.updateSongs(newSongs);
  }

  @override
  Future<Song> incrementPlayCount(Song song) async {
    final newSong = (song as SongModel).copyWith(playCount: song.playCount + 1);
    _songUpdateSubject.add({song.path: newSong});
    await _musicDataSource.updateSongs([newSong]);
    return newSong;
  }

  @override
  Future<void> setLikeCount(List<Song> songs, int count) async {
    if (0 <= count && count <= MAX_LIKE_COUNT) {
      final changedSongs = songs.where((e) => e.likeCount != count);
      final newSongs =
          changedSongs.map((e) => (e as SongModel).copyWith(likeCount: count)).toList();

      _songUpdateSubject.add({for (final s in newSongs) s.path: s});
      await _musicDataSource.updateSongs(newSongs);
    }
  }

  @override
  Future<void> incrementLikeCount(Song song) async {
    final count = song.likeCount < MAX_LIKE_COUNT ? song.likeCount + 1 : 0;
    await setLikeCount([song], count);
  }

  @override
  Future<Song> toggleNextSongLink(Song song) async {
    SongModel newSong;
    if (!song.next) {
      final successor = await _musicDataSource.getSuccessor(song as SongModel);
      newSong = song.copyWith(next: successor != null);
    } else {
      newSong = (song as SongModel).copyWith(next: false);
    }
    _songUpdateSubject.add({song.path: newSong});
    await _musicDataSource.updateSongs([newSong]);
    return newSong;
  }

  @override
  Future<Song> togglePreviousSongLink(Song song) async {
    SongModel newSong;
    if (!song.previous) {
      final predecessor = await _musicDataSource.getPredecessor(song as SongModel);
      newSong = song.copyWith(previous: predecessor != null);
    } else {
      newSong = (song as SongModel).copyWith(previous: false);
    }
    _songUpdateSubject.add({song.path: newSong});
    await _musicDataSource.updateSongs([newSong]);
    return newSong;
  }

  @override
  Future<List<Song>> getPredecessors(Song song) async {
    final List<Song> songs = [];
    Song? currentSong = song;

    while (currentSong!.previous) {
      currentSong = await _musicDataSource.getPredecessor(currentSong as SongModel);
      if (currentSong == null) break;
      songs.add(currentSong);
    }

    return songs.reversed.toList();
  }

  @override
  Future<List<Song>> getSuccessors(Song song) async {
    final List<Song> songs = [];
    Song? currentSong = song;

    while (currentSong!.next) {
      currentSong = await _musicDataSource.getSuccessor(currentSong as SongModel);
      if (currentSong == null) break;
      songs.add(currentSong);
    }

    return songs.toList();
  }

  List<Song> _sortHighlightedSongs(List<Song> songs) {
    return songs
      ..sort(
        (a, b) {
          int r = -a.likeCount.compareTo(b.likeCount);
          if (r == 0) r = -a.playCount.compareTo(b.playCount);
          if (r == 0) r = a.title.compareTo(b.title);
          return r;
        },
      );
  }

  List<Song> _sortAlbumSongs(List<Song> songs) {
    return songs
      ..sort((a, b) {
        if (a.discNumber != b.discNumber) return a.discNumber.compareTo(b.discNumber);
        if (a.trackNumber != b.trackNumber) return a.trackNumber.compareTo(b.trackNumber);
        return compareNatural(a.title, b.title);
      });
  }

  List<Album> _sortArtistAlbums(List<Album> albums) {
    return albums
      ..sort((a, b) {
        if (b.pubYear == null) return -1;
        if (a.pubYear == null) return 1;

        return -a.pubYear!.compareTo(b.pubYear!);
      });
  }

  @override
  Future<List<Album>> searchAlbums(String searchText, {int? limit}) async {
    if (searchText == '') return [];

    final searchTextLower = searchText.toLowerCase();

    // TODO: need to clean the string? sql injection?
    final dbResult = await _musicDataSource.searchAlbums(_fuzzy(searchTextLower));

    dbResult.sort((a, b) => -_similarity(a.title.toLowerCase(), searchTextLower)
        .compareTo(_similarity(b.title.toLowerCase(), searchTextLower)));

    if (limit != null) return dbResult.take(limit).toList();
    return dbResult;
  }

  @override
  Future<List<Artist>> searchArtists(String searchText, {int? limit}) async {
    if (searchText == '') return [];

    final searchTextLower = searchText.toLowerCase();

    // TODO: need to clean the string? sql injection?
    final dbResult = await _musicDataSource.searchArtists(_fuzzy(searchTextLower));

    dbResult.sort((a, b) => -_similarity(a.name.toLowerCase(), searchTextLower)
        .compareTo(_similarity(b.name.toLowerCase(), searchTextLower)));

    if (limit != null) return dbResult.take(limit).toList();
    return dbResult;
  }

  @override
  Future<List<Song>> searchSongs(String searchText, {int? limit}) async {
    if (searchText == '') return [];

    final searchTextLower = searchText.toLowerCase();

    // TODO: need to clean the string? sql injection?
    final dbResult = await _musicDataSource.searchSongs(_fuzzy(searchTextLower));

    dbResult.sort((a, b) => -_similarity(a.title.toLowerCase(), searchTextLower)
        .compareTo(_similarity(b.title.toLowerCase(), searchTextLower)));

    if (limit != null) return dbResult.take(limit).toList();
    return dbResult;
  }

  @override
  Future<List<Playlist>> searchPlaylists(String searchText, {int? limit}) async {
    if (searchText == '') return [];

    final searchTextLower = searchText.toLowerCase();

    // TODO: need to clean the string? sql injection?
    final dbResult = await _playlistDataSource.searchPlaylists(_fuzzy(searchTextLower));

    dbResult.sort((a, b) => -_similarity(a.name.toLowerCase(), searchTextLower)
        .compareTo(_similarity(b.name.toLowerCase(), searchTextLower)));

    if (limit != null) return dbResult.take(limit).toList();
    return dbResult;
  }

  @override
  Future<List<SmartList>> searchSmartLists(String searchText, {int? limit}) async {
    if (searchText == '') return [];

    final searchTextLower = searchText.toLowerCase();

    // TODO: need to clean the string? sql injection?
    final dbResult = await _playlistDataSource.searchSmartLists(_fuzzy(searchTextLower));

    dbResult.sort((a, b) => -_similarity(a.name.toLowerCase(), searchTextLower)
        .compareTo(_similarity(b.name.toLowerCase(), searchTextLower)));

    if (limit != null) return dbResult.take(limit).toList();
    return dbResult;
  }

  double _similarity(String value, String searchText) {
    return value.startsWith(searchText)
        ? value.similarityTo(searchText) + 1
        : value.similarityTo(searchText);
  }

  String _fuzzy(String text) {
    final String fuzzyText = text
        .replaceAll(RegExp(r'[aáàäâã]'), '[aáàäâã]')
        .replaceAll(RegExp(r'[eéèëê]'), '[eéèëê]')
        .replaceAll(RegExp(r'[iíìî]'), '[iíìî]')
        .replaceAll(RegExp(r'[oóòöôõ]'), '[oóòöôõ]')
        .replaceAll(RegExp(r'[uúùüû]'), '[uúùüû]')
        .replaceAll('.', '\\.')
        .replaceAll('?', '\\?');
    return '.*$fuzzyText.*';
  }

  @override
  Future<void> addSongsToPlaylist(Playlist playlist, List<Song> songs) async {
    _playlistDataSource.addSongsToPlaylist(
        playlist as PlaylistModel, songs.map((e) => e as SongModel).toList());
  }

  @override
  Stream<Playlist> getPlaylistStream(int playlistId) {
    return _playlistDataSource.getPlaylistStream(playlistId);
  }

  @override
  Future<void> insertPlaylist(
    String name,
    String iconString,
    String gradientString,
    ShuffleMode? shuffleMode, {
    List<Song> songs = const [],
  }) async {
    await _playlistDataSource.insertPlaylist(
      name,
      iconString,
      gradientString,
      shuffleMode,
      songs: songs.map((e) => e as SongModel).toList(),
    );
  }

  @override
  Stream<List<Playlist>> get playlistsStream => _playlistDataSource.playlistsStream;

  @override
  Future<void> removePlaylist(Playlist playlist) async {
    _playlistDataSource.removePlaylist(playlist as PlaylistModel);
  }

  @override
  Future<void> updatePlaylist(Playlist playlist) async {
    _playlistDataSource.updatePlaylist(PlaylistModel.fromPlaylist(playlist));
  }

  @override
  Future<void> movePlaylistEntry(int playlistId, int oldIndex, int newIndex) async {
    _playlistDataSource.moveEntry(playlistId, oldIndex, newIndex);
  }

  @override
  Future<List<RemovedPlaylistEntry>> removePlaylistEntries(int playlistId, List<int> indices) =>
      _playlistDataSource.removeIndices(playlistId, indices);

  @override
  Future<bool> restorePlaylistEntries(int playlistId, List<RemovedPlaylistEntry> entries) =>
      _playlistDataSource.restoreEntries(playlistId, entries);

  @override
  Future<void> insertSmartList({
    required String name,
    required Filter filter,
    required OrderBy orderBy,
    required String iconString,
    required String gradientString,
    ShuffleMode? shuffleMode,
  }) {
    return _playlistDataSource.insertSmartList(
      name,
      filter,
      orderBy,
      iconString,
      gradientString,
      shuffleMode,
    );
  }

  @override
  Future<void> removeSmartList(SmartList smartList) =>
      _playlistDataSource.removeSmartList(smartList as SmartListModel);

  @override
  Stream<List<SmartList>> get smartListsStream => _playlistDataSource.smartListsStream;

  @override
  Stream<SmartList> getSmartListStream(int smartListId) =>
      _playlistDataSource.getSmartListStream(smartListId);

  @override
  Future<void> updateSmartList(SmartList smartList) {
    return _playlistDataSource.updateSmartList(SmartListModel.fromSmartList(smartList));
  }

  @override
  Stream<Song> getSongStream(String path) {
    return _musicDataSource.getSongStream(path);
  }

  @override
  Future<int?> getAlbumId(String title, String artist, int? year) async {
    return _musicDataSource.getAlbumId(title, artist, year);
  }

  @override
  Stream<List<CustomList>> getCustomListsStream({
    HomePlaylistsOrder orderCriterion = HomePlaylistsOrder.name,
    OrderDirection orderDirection = OrderDirection.ascending,
    HomePlaylistsFilter filter = HomePlaylistsFilter.both,
    int? limit,
  }) {
    final List<Stream<List<CustomList>>> streams = [];
    if ([HomePlaylistsFilter.both, HomePlaylistsFilter.smartlists].contains(filter)) {
      streams.add(_playlistDataSource.smartListsStream);
    }
    if ([HomePlaylistsFilter.both, HomePlaylistsFilter.playlists].contains(filter)) {
      streams.add(_playlistDataSource.playlistsStream);
    }

    return Rx.combineLatest(streams, (List<List<CustomList>> lists) {
      List<CustomList> combined = lists.expand((element) => element).toList();

      switch (orderCriterion) {
        case HomePlaylistsOrder.name:
          combined.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
          break;
        case HomePlaylistsOrder.creationDate:
          combined.sort((a, b) => a.timeCreated.compareTo(b.timeCreated));
          break;
        case HomePlaylistsOrder.changeDate:
          combined.sort((a, b) => a.timeChanged.compareTo(b.timeChanged));
          break;
        case HomePlaylistsOrder.history:
          combined.sort((a, b) => a.timeLastPlayed.compareTo(b.timeLastPlayed));
          break;
      }

      if (orderDirection == OrderDirection.descending) {
        combined = combined.reversed.toList();
      }

      if (limit != null && limit > 0) {
        combined = combined.take(limit).toList();
      }

      return combined;
    });
  }

  @override
  Future<void> addBlockedFiles(List<String> paths, bool delete) async {
    if (delete) {
      _songRemovalSubject.add(paths);
      await _playlistDataSource.removeBlockedSongs(paths);
    }
    await _musicDataSource.addBlockedFiles(paths, delete);
    _updateHighlightStreams();
  }

  @override
  Future<void> removeBlockedFiles(List<String> paths) async {
    await _musicDataSource.removeBlockedFiles(paths);
  }

  @override
  Future<List<bool>> isSongFirstLast(Song song) async {
    final songs =
        await _musicDataSource.getSongsFromSameAlbum(song as SongModel).then(_sortAlbumSongs);

    return [songs.indexOf(song) == 0, songs.indexOf(song) == songs.length - 1];
  }

  Future<void> _updateHighlightStreams() async {
    _getAlbumOfDay().then((value) {
      if (value != null) {
        _albumOfDaySubject.add(value);
      }
    });
    _getArtistOfDay().then((value) {
      if (value != null) {
        _artistOfDaySubject.add(value);
      }
    });
  }

  Future<Album?> _getAlbumOfDay() async {
    final storedAlbum = await _musicDataSource.getAlbumOfDay();
    if (storedAlbum == null || !_isSameDay(storedAlbum.date)) {
      final albums = await _musicDataSource.albumStream.first;
      if (albums.isNotEmpty) {
        final rng = Random();
        final index = rng.nextInt(albums.length);
        _musicDataSource.setAlbumOfDay(AlbumOfDay(albums[index], _day(DateTime.now())));
        return albums[index];
      }
    }
    return storedAlbum?.albumModel;
  }

  Future<Artist?> _getArtistOfDay() async {
    final storedArtist = await _musicDataSource.getArtistOfDay();
    if (storedArtist == null || !_isSameDay(storedArtist.date)) {
      final artists = await _musicDataSource.artistStream.first;
      if (artists.isNotEmpty) {
        final rng = Random();
        final index = rng.nextInt(artists.length);
        _musicDataSource.setArtistOfDay(ArtistOfDay(artists[index], _day(DateTime.now())));
        return artists[index];
      }
    }
    return storedArtist?.artistModel;
  }

  bool _isSameDay(DateTime date) {
    return _day(DateTime.now()).difference(_day(date)).inDays < 1;
  }

  DateTime _day(DateTime dateTime) {
    return DateTime(dateTime.year, dateTime.month, dateTime.day);
  }

  @override
  ValueStream<int?> get numFileStream => _localMusicFetcher.fileNumStream;

  @override
  ValueStream<int?> get progressStream => _localMusicFetcher.progressStream;
}

ProcessedCover _processCoverImage((Uint8List, List<double>?) input) => processCoverImage(
      input.$1,
      crop: input.$2 == null ? null : CoverCrop.fromList(input.$2!),
    );

/// A cover image prepared for storage, together with its accent color.
class ProcessedCover {
  const ProcessedCover({required this.jpegBytes, required this.accentColor});

  /// The cropped, downscaled cover encoded as JPEG.
  final Uint8List jpegBytes;

  /// ARGB value of the accent color derived from the cover.
  final int accentColor;
}

/// Decodes [imageBytes], applies [crop], downscales it, encodes it as JPEG and
/// derives its accent color. Without [crop], the full image is resized without
/// changing its aspect ratio.
///
/// Decoding and resizing a full-size photo is too slow for the main isolate,
/// so this is meant to be run via `compute`.
ProcessedCover processCoverImage(
  Uint8List imageBytes, {
  CoverCrop? crop,
}) {
  final decoded = _decodeCoverImage(imageBytes);
  if (decoded == null) {
    throw ArgumentError('Could not decode the picked cover image');
  }

  final cover = _selectedCoverImage(decoded, crop);
  return ProcessedCover(
    jpegBytes: img.encodeJpg(cover, quality: 90),
    accentColor: getBackgroundColor(cover).toARGB32(),
  );
}

img.Image _selectedCoverImage(img.Image image, CoverCrop? crop) {
  var cover = image;
  if (crop != null) {
    final selection = crop.toRect();
    final width = (selection.width * image.width).round().clamp(1, image.width);
    final height = (selection.height * image.height).round().clamp(1, image.height);
    final left = (selection.left * image.width).floor().clamp(0, image.width - width);
    final top = (selection.top * image.height).floor().clamp(0, image.height - height);

    cover = img.copyCrop(
      image,
      x: left,
      y: top,
      width: width,
      height: height,
    );
  }

  final longestSide = max(cover.width, cover.height);
  if (longestSide > MAX_COVER_SIZE) {
    final scale = MAX_COVER_SIZE / longestSide;
    cover = img.copyResize(
      cover,
      width: max(1, (cover.width * scale).round()),
      height: max(1, (cover.height * scale).round()),
    );
  }
  return cover;
}

/// Decodes [bytes], returning `null` for data that is not a supported image.
img.Image? _decodeCoverImage(Uint8List bytes) {
  try {
    return img.decodeImage(bytes);
  } catch (_) {
    // The image package throws for some malformed inputs instead of returning
    // null.
    return null;
  }
}
