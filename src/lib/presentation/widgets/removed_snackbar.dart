import 'package:flutter/material.dart';
import 'package:mucke/l10n/localizations.dart';

import '../../domain/entities/song.dart';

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
      content: Text(
        songs.length == 1 ? l10n.songRemoved(songs.first.title) : l10n.nSongsRemoved(songs.length),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      action: SnackBarAction(
        label: l10n.undo,
        onPressed: () async {
          final success = await onUndo();
          if (!success && messenger.mounted)
            messenger.showSnackBar(SnackBar(content: Text(l10n.undoNotPossible)));
        },
      ),
      // keep the button next to the text
      actionOverflowThreshold: 0.5,
      duration: const Duration(seconds: 10),
      // snackbars with an action don't disappear on their own by default
      persist: false,
      showCloseIcon: true,
    ),
  );
}
