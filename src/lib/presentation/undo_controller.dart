import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mucke/l10n/localizations.dart';

import 'widgets/undo_bar.dart';

/// Offers to undo the latest destructive action for a limited time.
///
/// If the action affected a single position of a list, the offer is shown right there by an
/// [UndoSlot]. Otherwise, it is shown in a snackbar.
class UndoController extends ChangeNotifier {
  static const Duration duration = Duration(seconds: 10);

  UndoableAction? _action;
  Timer? _timer;
  bool _isUndoing = false;

  late ScaffoldMessengerState _messenger;
  late L10n _l10n;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _snackBar;

  /// The action that can be undone.
  UndoableAction? get action => _action;

  void show(BuildContext context, UndoableAction action) {
    // the offer might outlive the page that requested it
    _messenger = ScaffoldMessenger.of(context);
    _l10n = L10n.of(context)!;
    _action = action;
    _update();
  }

  Future<void> undo() async {
    final action = _action;
    if (_isUndoing || action == null) return;
    _isUndoing = true;
    _timer?.cancel();

    bool success = false;
    try {
      success = await action.undo();
    } finally {
      _isUndoing = false;
      // there might be a new action by now
      if (_action == action) dismiss();
    }

    if (!success && _messenger.mounted)
      _messenger.showSnackBar(SnackBar(content: Text(_l10n.undoNotPossible)));
  }

  /// Stop offering to undo the action.
  void dismiss() {
    _action = null;
    _update();
  }

  /// Restart the timer and show or hide the offer, depending on [_action].
  void _update() {
    _timer?.cancel();
    _timer = _action == null ? null : Timer(duration, dismiss);

    _snackBar?.close();
    _snackBar = null;
    final action = _action;
    if (action != null && action.list == null && _messenger.mounted) _showSnackBar(action);

    notifyListeners();
  }

  void _showSnackBar(UndoableAction action) {
    _messenger.removeCurrentSnackBar();
    final snackBar = _messenger.showSnackBar(
      SnackBar(
        content: UndoBar(message: action.message, onUndo: undo, onDismiss: dismiss),
        padding: EdgeInsets.zero,
        // closed by the timer
        duration: const Duration(days: 1),
        dismissDirection: DismissDirection.none,
      ),
    );
    _snackBar = snackBar;
    snackBar.closed.then((_) {
      if (_snackBar == snackBar) _snackBar = null;
    });
  }
}

class UndoableAction {
  const UndoableAction({required this.message, required this.undo, this.list, this.position = 0});

  final String message;

  /// Should return false, if the action can't be undone anymore.
  final Future<bool> Function() undo;

  /// Identifies the list that contained the affected item at [position].
  /// If null, the offer is shown in a snackbar.
  final String? list;
  final int position;
}
