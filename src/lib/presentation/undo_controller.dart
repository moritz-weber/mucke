import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mucke/l10n/localizations.dart';

import 'widgets/undo_bar.dart';

/// Offers to undo destructive actions for a limited time.
///
/// If the action affected a single position of a list, the offer is shown right there by an
/// [UndoSlot]. Otherwise, it is shown in a snackbar.
///
/// If there are several actions in quick succession, they can be undone one after the other,
/// starting with the latest. This way, every action is reverted in the same state it left behind.
class UndoController extends ChangeNotifier {
  static const Duration duration = Duration(seconds: 10);

  final List<UndoableAction> _actions = [];
  Timer? _timer;
  bool _isUndoing = false;

  late ScaffoldMessengerState _messenger;
  late L10n _l10n;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _snackBar;

  /// The action that is going to be undone next.
  UndoableAction? get latest => _actions.lastOrNull;

  void show(BuildContext context, UndoableAction action) {
    // the offer might outlive the page that requested it
    _messenger = ScaffoldMessenger.of(context);
    _l10n = L10n.of(context)!;
    _actions.add(action);
    _update();
  }

  Future<void> undoLatest() async {
    if (_isUndoing || _actions.isEmpty) return;
    _isUndoing = true;
    _timer?.cancel();

    final action = _actions.last;
    bool success = false;
    try {
      success = await action.undo();
    } finally {
      _isUndoing = false;
      if (success)
        _actions.remove(action);
      else
        _actions.clear();
      _update();
    }

    if (!success && _messenger.mounted)
      _messenger.showSnackBar(SnackBar(content: Text(_l10n.undoNotPossible)));
  }

  /// Give up the possibility to undo the actions.
  void dismiss() {
    _actions.clear();
    _update();
  }

  void _update() {
    _timer?.cancel();
    _timer = _actions.isEmpty ? null : Timer(duration, dismiss);

    _snackBar?.close();
    _snackBar = null;
    if (latest != null && latest!.list == null && _messenger.mounted) _showSnackBar(latest!);

    notifyListeners();
  }

  void _showSnackBar(UndoableAction action) {
    _messenger.removeCurrentSnackBar();
    final snackBar = _messenger.showSnackBar(
      SnackBar(
        content: UndoBar(message: action.message, onUndo: undoLatest, onDismiss: dismiss),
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
  final String? list;
  final int position;
}
