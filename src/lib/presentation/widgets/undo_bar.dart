import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';

import '../theming.dart';
import '../undo_controller.dart';

/// Offers to undo the removal of a list item at the position where the item has been.
class UndoSlot extends StatelessWidget {
  /// Shows the offer above the [child], which took the [position] of the removed item.
  const UndoSlot({Key? key, required this.list, required this.position, required Widget this.child})
      : super(key: key);

  /// Shows the offer at the end of a list of the given [length].
  const UndoSlot.end({Key? key, required this.list, required int length})
      : position = length,
        child = null,
        super(key: key);

  final String list;
  final int position;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final undoController = GetIt.I<UndoController>();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListenableBuilder(
          listenable: undoController,
          builder: (context, _) {
            final action = undoController.action;
            // the end of the list also covers positions that do not exist anymore
            final isVisible = action != null &&
                action.list == list &&
                (action.position == position || child == null && action.position > position);

            // no height, but the full width of the list
            if (!isVisible) return const SizedBox(width: double.infinity);

            return GestureDetector(
              // do not drag the child
              onLongPress: () {},
              child: UndoBar(
                message: action.message,
                onUndo: undoController.undo,
                onDismiss: undoController.dismiss,
              ),
            );
          },
        ),
        if (child != null) child!,
      ],
    );
  }
}

/// A message with a prominent undo button and a smaller button to dismiss it.
class UndoBar extends StatelessWidget {
  const UndoBar({
    Key? key,
    required this.message,
    required this.onUndo,
    required this.onDismiss,
  }) : super(key: key);

  final String message;
  final VoidCallback onUndo;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        // the height of a list item
        constraints: const BoxConstraints(minHeight: 72.0),
        color: DARK3,
        padding: const EdgeInsets.only(left: HORIZONTAL_PADDING, right: 4.0),
        child: Row(
          children: [
            Expanded(
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14.0, color: Colors.white70),
              ),
            ),
            const SizedBox(width: 8.0),
            ElevatedButton.icon(
              onPressed: onUndo,
              icon: const Icon(Icons.undo_rounded, size: 24.0),
              label: Text(L10n.of(context)!.undo, maxLines: 1),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0.0, 48.0),
                padding: const EdgeInsets.only(left: 12.0, right: 16.0),
                iconColor: Colors.white,
                textStyle: const TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
              ),
            ),
            IconButton(
              onPressed: onDismiss,
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              icon: const CircleAvatar(
                radius: 14.0,
                backgroundColor: DARK4,
                child: Icon(Icons.close_rounded, size: 20.0, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
