import 'package:flutter/material.dart';
import 'package:mucke/l10n/localizations.dart';

import '../../../domain/entities/playlist.dart';
import '../../../domain/entities/song.dart';
import '../../utils.dart';

class RemoveFromPlaylistTile extends StatelessWidget {
  const RemoveFromPlaylistTile({
    Key? key,
    required this.songs,
    required this.songPositions,
    required this.playlist,
    this.callback,
  }) : super(key: key);

  final List<Song> songs;
  final List<int> songPositions;
  final Playlist playlist;
  final Function? callback;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(L10n.of(context)!.removeFromPlaylist),
      leading: const Icon(Icons.playlist_remove_rounded),
      onTap: () {
        removeFromPlaylist(context, playlist: playlist, songs: songs, positions: songPositions);
        callback?.call();
        Navigator.of(context, rootNavigator: true).pop();
      },
    );
  }
}
