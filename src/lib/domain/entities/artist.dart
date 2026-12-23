import 'dart:ui';

import 'package:equatable/equatable.dart';

import 'playable.dart';

class Artist extends Equatable implements Playable {
  const Artist({
    required this.id,
    required this.name,
    this.coverPath,
    this.color,
    this.customCover = false,
  });

  final int id;
  final String name;
  final String? coverPath;
  final Color? color;
  final bool customCover;

  @override
  List<Object?> get props => [id, name, coverPath, color, customCover];

  @override
  PlayableType get type => PlayableType.artist;
  
  @override
  String get identifier => id.toString();
  
  @override
  String get title => name;
}
