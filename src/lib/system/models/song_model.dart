import 'dart:io';
import 'dart:ui';

import 'package:audio_service/audio_service.dart';
import 'package:drift/drift.dart';
import 'package:haudiotagger/haudiotagger.dart';
import 'package:path/path.dart' as p;

import '../../constants.dart';
import '../../domain/entities/song.dart';
import '../datasources/drift_database.dart';
import 'default_values.dart';
import 'synced_lyrics_model.dart';

class SongModel extends Song {
  const SongModel({
    required String title,
    required String album,
    required int albumId,
    required String artist,
    required String path,
    required Duration duration,
    required int blockLevel,
    String? albumArtPath,
    Color? color,
    required int discNumber,
    required bool next,
    required bool previous,
    required int trackNumber,
    required int likeCount,
    required int playCount,
    required DateTime timeAdded,
    required this.lastModified,
    int? year,
    String? lyrics,
    SyncedLyricsModel? syncedLyrics,
  }) : super(
          album: album,
          albumId: albumId,
          artist: artist,
          blockLevel: blockLevel,
          duration: duration,
          path: path,
          title: title,
          albumArtPath: albumArtPath,
          color: color,
          discNumber: discNumber,
          next: next,
          previous: previous,
          trackNumber: trackNumber,
          likeCount: likeCount,
          playCount: playCount,
          timeAdded: timeAdded,
          year: year,
          lyrics: lyrics,
          syncedLyrics: syncedLyrics,
        );

  factory SongModel.fromDrift(DriftSong driftSong) {
    Color? color;
    if (driftSong.color != null) color = Color(driftSong.color!);

    return SongModel(
      album: driftSong.albumTitle,
      albumId: driftSong.albumId,
      artist: driftSong.artist,
      blockLevel: driftSong.blockLevel,
      duration: Duration(milliseconds: driftSong.duration),
      path: driftSong.path,
      title: driftSong.title,
      albumArtPath: driftSong.albumArtPath,
      color: color,
      discNumber: driftSong.discNumber,
      next: driftSong.next,
      previous: driftSong.previous,
      trackNumber: driftSong.trackNumber,
      likeCount: driftSong.likeCount,
      playCount: driftSong.playCount,
      timeAdded: driftSong.timeAdded,
      lastModified: driftSong.lastModified,
      year: driftSong.year,
      lyrics: driftSong.lyrics,
      syncedLyrics: SyncedLyricsModel.fromJson(driftSong.syncedLyrics),
    );
  }

  factory SongModel.fromMetadata({
    required String path,
    required Tag songData,
    String? albumArtPath,
    Color? color,
    required int albumId,
    required DateTime lastModified,
    SyncedLyricsModel? syncedLyrics,
  }) {
    return SongModel(
      title: songData.title ?? p.basenameWithoutExtension(path),
      artist: songData.trackArtist ?? DEF_ARTIST,
      album: songData.album ?? DEF_ALBUM,
      albumId: albumId,
      path: path,
      duration: songData.duration != null
          ? Duration(seconds: songData.duration!)
          : const Duration(milliseconds: DEF_DURATION),
      blockLevel: 0,
      discNumber: songData.discNumber ?? 1,
      trackNumber: songData.trackNumber ?? 1,
      albumArtPath: albumArtPath,
      color: color,
      next: false,
      previous: false,
      likeCount: 0,
      playCount: 0,
      year: songData.year,
      timeAdded: DateTime.fromMillisecondsSinceEpoch(0),
      lastModified: lastModified,
      lyrics: syncedLyrics != null ? null : songData.lyrics,
      syncedLyrics: syncedLyrics,
    );
  }

  final DateTime lastModified;

  /// Returns a copy with a replaced cover. Unlike [copyWith], this can also
  /// remove the cover by passing `null`.
  SongModel withCover({String? albumArtPath, Color? color}) => SongModel(
        album: album,
        albumId: albumId,
        artist: artist,
        blockLevel: blockLevel,
        duration: duration,
        path: path,
        title: title,
        albumArtPath: albumArtPath,
        color: color,
        discNumber: discNumber,
        next: next,
        previous: previous,
        trackNumber: trackNumber,
        likeCount: likeCount,
        playCount: playCount,
        timeAdded: timeAdded,
        lastModified: lastModified,
        year: year,
        lyrics: lyrics,
        syncedLyrics: syncedLyrics as SyncedLyricsModel?,
      );

  @override
  String toString() {
    return '$title';
  }

  SongModel copyWith({
    String? album,
    int? albumId,
    String? artist,
    int? blockLevel,
    Duration? duration,
    String? path,
    String? title,
    String? albumArtPath,
    Color? color,
    int? discNumber,
    bool? next,
    bool? previous,
    int? trackNumber,
    int? likeCount,
    int? playCount,
    DateTime? timeAdded,
    DateTime? lastModified,
    int? year,
    String? lyrics,
    SyncedLyricsModel? syncedLyrics,
  }) =>
      SongModel(
        album: album ?? this.album,
        albumId: albumId ?? this.albumId,
        artist: artist ?? this.artist,
        blockLevel: blockLevel ?? this.blockLevel,
        duration: duration ?? this.duration,
        path: path ?? this.path,
        title: title ?? this.title,
        albumArtPath: albumArtPath ?? this.albumArtPath,
        color: color ?? this.color,
        discNumber: discNumber ?? this.discNumber,
        next: next ?? this.next,
        previous: previous ?? this.previous,
        trackNumber: trackNumber ?? this.trackNumber,
        likeCount: likeCount ?? this.likeCount,
        playCount: playCount ?? this.playCount,
        timeAdded: timeAdded ?? this.timeAdded,
        lastModified: lastModified ?? this.lastModified,
        year: year ?? this.year,
        lyrics: lyrics ?? this.lyrics,
        syncedLyrics: syncedLyrics ?? this.syncedLyrics as SyncedLyricsModel?,
      );

  SongsCompanion toSongsCompanion() => SongsCompanion(
        albumTitle: Value(album),
        albumId: Value(albumId),
        artist: Value(artist),
        blockLevel: Value(blockLevel),
        duration: Value(duration.inMilliseconds),
        path: Value(path),
        title: Value(title),
        albumArtPath: Value(albumArtPath),
        color: Value(color?.toARGB32()),
        discNumber: Value(discNumber),
        year: Value(year),
        next: Value(next),
        previous: Value(previous),
        trackNumber: Value(trackNumber),
        likeCount: Value(likeCount),
        playCount: Value(playCount),
        timeAdded: Value(timeAdded),
        lastModified: Value(lastModified),
        lyrics: Value(lyrics),
        syncedLyrics: Value((syncedLyrics as SyncedLyricsModel?)?.toJson()),
      );

  SongsCompanion toDriftInsert() => SongsCompanion(
        albumTitle: Value(album),
        albumId: Value(albumId),
        artist: Value(artist),
        title: Value(title),
        path: Value(path),
        duration: Value(duration.inMilliseconds),
        albumArtPath: Value(albumArtPath),
        color: Value(color?.toARGB32()),
        discNumber: Value(discNumber),
        trackNumber: Value(trackNumber),
        year: Value(year),
        present: const Value(true),
        lastModified: Value(lastModified),
        lyrics: Value(lyrics),
        syncedLyrics: Value((syncedLyrics as SyncedLyricsModel?)?.toJson()),
      );

  MediaItem toMediaItem() {
    Uri? _artUri;
    if (albumArtPath != null) {
      if (Platform.isAndroid) {
        try {
          final formattedPath =
              albumArtPath!.startsWith('/') ? albumArtPath! : '/$albumArtPath';
          _artUri =
              Uri.parse('content://$PACKAGE_NAME.artprovider$formattedPath');
        } catch (_) {
          _artUri = Uri.file(albumArtPath!);
        }
      } else {
        _artUri = Uri.file(albumArtPath!);
      }
    }

    return MediaItem(
      id: path,
      title: title,
      album: album,
      artist: artist,
      duration: duration,
      artUri: _artUri,
      extras: {
        'albumId': albumId,
        'blockLevel': blockLevel,
        'discNumber': discNumber,
        'trackNumber': trackNumber,
        'year': year,
        'next': next,
        'previous': previous,
        'likeCount': likeCount,
        'playCount': playCount,
        'timeAdded': timeAdded.millisecondsSinceEpoch,
        'color': color?.toARGB32(),
      },
    );
  }

  Map<String, dynamic> toExportMap() => {
        'title': title,
        'album': album,
        'artist': artist,
        'albumId': albumId,
        'blockLevel': blockLevel,
        'next': next,
        'previous': previous,
        'likeCount': likeCount,
        'playCount': playCount,
        'timeAdded': timeAdded.millisecondsSinceEpoch,
      };
}

// TODO: maybe move to another file
extension SongModelExtension on MediaItem {
  String get previous => extras!['previous'] as String;
  String get next => extras!['next'] as String;
}
