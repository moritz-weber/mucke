import 'package:flutter/material.dart';

import '../gradients.dart';
import '../utils.dart';
import 'playlist_cover.dart';

class ArtistCover extends StatelessWidget {
  const ArtistCover({
    Key? key,
    required this.size,
    this.coverPath,
  }) : super(key: key);

  final double size;
  final String? coverPath;

  @override
  Widget build(BuildContext context) {
    if (coverPath == null) {
      return PlaylistCover(
        size: size,
        gradient: CUSTOM_GRADIENTS['kashmir']!,
        icon: Icons.person_rounded,
        circle: true,
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: Image(
          image: getArtistImage(coverPath),
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
