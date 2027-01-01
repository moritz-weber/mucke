import 'package:flutter/material.dart';
import 'package:mucke/l10n/localizations.dart';

import '../../domain/entities/song.dart';
import '../theming.dart';

/// Tells that items were removed from a list and offers to undo this.
///
/// Either [songs] or [message] must be provided. [onUndo] should return false,
/// if this is not possible anymore.
void showRemovalSnackBar(
  BuildContext context, {
  List<Song>? songs,
  String? message,
  required Future<bool> Function() onUndo,
}) {
  assert(songs != null || message != null);
  final l10n = L10n.of(context)!;
  final text = message ??
      (songs!.length == 1
          ? l10n.songRemoved(songs.first.title)
          : l10n.nSongsRemoved(songs.length));
  // the snackbar might outlive the page
  final messenger = ScaffoldMessenger.of(context);

  messenger.removeCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12.0),
          // easier to notice than a SnackBarAction
          Tooltip(
            message: l10n.undo,
            child: ElevatedButton(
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
              child: const Icon(Icons.undo_rounded),
            ),
          ),
        ],
      ),
      duration: const Duration(seconds: 10),
      showCloseIcon: true,
    ),
  );
}
