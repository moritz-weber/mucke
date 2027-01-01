import 'dart:async';

/// Owns the latest removal and its temporary restored-item highlight.
///
/// The owner decides the lifetime of this controller. In particular, playlist
/// stores are page-scoped while the queue store can be a singleton.
/// This is basically a blueprint for the undo mechanism.
class RemovalUndoController<T> {
  RemovalUndoController({
    required Future<bool> Function(T) restore,
    required Map<int, String> Function(T) getHighlightKeys,
    required void Function(Map<int, String>) onHighlight,
    required void Function() onClearHighlight,
    this.highlightDuration = const Duration(milliseconds: 1500),
  })  : _restore = restore,
        _getHighlightKeys = getHighlightKeys,
        _onHighlight = onHighlight,
        _onClearHighlight = onClearHighlight;

  final Future<bool> Function(T) _restore;
  final Map<int, String> Function(T) _getHighlightKeys;
  final void Function(Map<int, String>) _onHighlight;
  final void Function() _onClearHighlight;

  final Duration highlightDuration;

  Future<T>? _removal;
  Timer? _highlightTimer;

  /// Tracks a removal started by the owner and waits for it to finish.
  Future<void> trackRemoval(Future<T> removal) async {
    _removal = removal;
    await removal;
  }

  /// Undoes the latest removal, if there is one.
  ///
  /// [onUndone] is called after restoration, including when restoration returns
  /// false. This lets the owner update position-based state such as selection.
  Future<bool> undo({void Function()? onUndone}) async {
    final removal = _removal;
    if (removal == null) return false;

    _removal = null;
    final result = await removal;
    _highlight(_getHighlightKeys(result));
    final success = await _restore(result);
    onUndone?.call();
    return success;
  }

  void _highlight(Map<int, String> highlightKeys) {
    _highlightTimer?.cancel();
    _onHighlight(highlightKeys);
    _highlightTimer = Timer(highlightDuration, () {
      _onClearHighlight();
      _highlightTimer = null;
    });
  }

  /// Cancels the current highlight timer.
  ///
  /// The pending removal is deliberately retained: a snackbar may outlive its
  /// page and still offer undo after the page store has been disposed.
  void dispose() {
    _highlightTimer?.cancel();
    _highlightTimer = null;
    _onClearHighlight();
  }
}
