import 'dart:ui';

import 'package:drift/drift.dart';
import 'package:haudiotagger/haudiotagger.dart';

import '../../domain/entities/album.dart';
import '../datasources/drift_database.dart';
import 'default_values.dart';

class AlbumModel extends Album {
  const AlbumModel({
    required super.id,
    required super.title,
    required super.artist,
    super.albumArtPath,
    super.color,
    super.pubYear,
    super.customCover,
  });

  factory AlbumModel.fromDrift(DriftAlbum driftAlbum) {
    Color? color;
    if (driftAlbum.color != null) color = Color(driftAlbum.color!);

    return AlbumModel(
      id: driftAlbum.id,
      title: driftAlbum.title,
      artist: driftAlbum.artist,
      albumArtPath: driftAlbum.albumArtPath,
      color: color,
      pubYear: driftAlbum.year,
      customCover: driftAlbum.customCover,
    );
  }

  factory AlbumModel.fromMetadata({
    required Tag songData,
    required int albumId,
    String? albumArtPath,
    Color? color,
    bool customCover = false,
  }) {
    final artist = songData.albumArtist ?? songData.trackArtist;

    return AlbumModel(
      id: albumId,
      title: songData.album ?? DEF_ALBUM,
      artist: artist ?? DEF_ARTIST,
      albumArtPath: albumArtPath,
      color: color,
      pubYear: songData.year,
      customCover: customCover,
    );
  }

  @override
  String toString() {
    return '$title';
  }

  AlbumModel copyWith({
    String? artist,
    String? title,
    int? id,
    int? pubYear,
    String? albumArtPath,
    Color? color,
    bool? customCover,
  }) =>
      AlbumModel(
        artist: artist ?? this.artist,
        title: title ?? this.title,
        id: id ?? this.id,
        pubYear: pubYear ?? this.pubYear,
        albumArtPath: albumArtPath ?? this.albumArtPath,
        color: color ?? this.color,
        customCover: customCover ?? this.customCover,
      );

  AlbumsCompanion toAlbumsCompanion() => AlbumsCompanion(
        id: Value(id),
        title: Value(title),
        artist: Value(artist),
        albumArtPath: Value(albumArtPath),
        color: Value(color?.toARGB32()),
        year: Value(pubYear),
        customCover: Value(customCover),
      );

  Map<String, dynamic> toExportMap({String? coverFile}) => {
        'title': title,
        'artist': artist,
        'customCover': customCover,
        if (coverFile != null) ...{
          'year': pubYear,
          'color': color?.toARGB32(),
          'coverFile': coverFile,
        },
      };
}

class AlbumOfDay {
  AlbumOfDay(this.albumModel, this.date);

  final AlbumModel albumModel;
  final DateTime date;

  String toJSON() {
    return '{"id": ${albumModel.id}, "date": ${date.millisecondsSinceEpoch}}';
  }
}
