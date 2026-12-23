import 'dart:ui';

import 'package:drift/drift.dart';

import '../../domain/entities/artist.dart';
import '../datasources/drift_database.dart';

class ArtistModel extends Artist {
  const ArtistModel({
    required super.id,
    required super.name,
    super.coverPath,
    super.color,
    super.customCover,
  });

  factory ArtistModel.fromDrift(DriftArtist driftArtist) {
    Color? color;
    if (driftArtist.color != null) color = Color(driftArtist.color!);

    return ArtistModel(
      name: driftArtist.name,
      id: driftArtist.id,
      coverPath: driftArtist.coverPath,
      color: color,
      customCover: driftArtist.customCover,
    );
  }

  @override
  String toString() {
    return name;
  }

  ArtistModel copyWith({
    int? id,
    String? name,
    String? coverPath,
    Color? color,
    bool? customCover,
  }) =>
      ArtistModel(
        id: id ?? this.id,
        name: name ?? this.name,
        coverPath: coverPath ?? this.coverPath,
        color: color ?? this.color,
        customCover: customCover ?? this.customCover,
      );

  ArtistModel withCover({
    String? coverPath,
    Color? color,
    bool customCover = false,
  }) =>
      ArtistModel(
        id: id,
        name: name,
        coverPath: coverPath,
        color: color,
        customCover: customCover,
      );

  ArtistsCompanion toArtistsCompanion() => ArtistsCompanion(
        id: Value(id),
        name: Value(name),
        coverPath: Value(coverPath),
        color: Value(color?.toARGB32()),
        customCover: Value(customCover),
      );

  Map<String, dynamic> toExportMap({String? coverFile}) => {
        'name': name,
        'customCover': customCover,
        if (coverFile != null) ...{
          'color': color?.toARGB32(),
          'coverFile': coverFile,
        },
      };
}

class ArtistOfDay {
  ArtistOfDay(this.artistModel, this.date);

  final ArtistModel artistModel;
  final DateTime date;

  String toJSON() {
    return '{"id": ${artistModel.id}, "date": ${date.millisecondsSinceEpoch}}';
  }
}
