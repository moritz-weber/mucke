import 'package:flutter/material.dart';
import 'package:mucke/l10n/localizations.dart';

class RemoveFromPlaylistTile extends StatelessWidget {
  const RemoveFromPlaylistTile({Key? key, required this.onRemove}) : super(key: key);

  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(L10n.of(context)!.removeFromPlaylist),
      leading: const Icon(Icons.playlist_remove_rounded),
      onTap: () {
        onRemove();
        Navigator.of(context, rootNavigator: true).pop();
      },
    );
  }
}
