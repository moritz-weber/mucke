import 'package:flutter/material.dart';
import 'package:mucke/l10n/localizations.dart';

import '../../domain/entities/song.dart';
import '../theming.dart';

/// Tells that the [songs] were removed from a list and offers to undo this.
///
/// [onUndo] should return false, if this is not possible anymore.
void showRemovedSnackBar(
  BuildContext context, {
  required List<Song> songs,
  required Future<bool> Function() onUndo,
}) {
  final l10n = L10n.of(context)!;
  // the snackbar might outlive the page
  final messenger = ScaffoldMessenger.of(context);

  messenger.removeCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Expanded(
            child: Text(
              songs.length == 1
                  ? l10n.songRemoved(songs.first.title)
                  : l10n.nSongsRemoved(songs.length),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12.0),
          // easier to notice than a SnackBarAction
          ElevatedButton.icon(
            icon: const Icon(Icons.undo_rounded),
            label: Text(l10n.undo),
            onPressed: () async {
              messenger.hideCurrentSnackBar();
              final success = await onUndo();
              if (!success && messenger.mounted)
                messenger.showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.error_rounded, color: RED),
                        const SizedBox(width: 16.0),
                        Expanded(child: Text(l10n.undoNotPossible)),
                      ],
                    ),
                    showCloseIcon: true,
                  ),
                );
            },
          ),
        ],
      ),
      duration: const Duration(seconds: 10),
      showCloseIcon: true,
    ),
  );
}
