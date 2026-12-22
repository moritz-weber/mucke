import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mucke/l10n/localizations.dart';

import '../theming.dart';

/// Lets the user remove a list item by deliberately swiping it to the side.
///
/// This is used instead of a [Dismissible], because that dismisses an item on every fast enough
/// fling, no matter how short it is and how high the threshold is set. Here, only the distance
/// between touching and releasing the screen counts, never the speed.
///
/// To avoid removing items by accident
/// - the finger needs to travel at least [threshold] of the item's width,
/// - only swipes in reading direction count. A swipe from the right edge of the screen to the left
///   is commonly used as Android's back gesture,
/// - touches starting in the area of the system's back gestures are ignored,
/// - vertical scrolling takes precedence when moving the finger diagonally,
/// - moving the finger back or an interruption by the system cancels the removal.
class SwipeToRemove extends StatefulWidget {
  const SwipeToRemove({
    Key? key,
    required this.child,
    required this.onRemove,
    this.icon = Icons.playlist_remove_rounded,
    this.enabled = true,
  }) : super(key: key);

  /// The fraction of the item's width the finger has to travel.
  static const double threshold = 0.6;

  final Widget child;
  final VoidCallback onRemove;
  final IconData icon;
  final bool enabled;

  @override
  State<SwipeToRemove> createState() => _SwipeToRemoveState();
}

class _SwipeToRemoveState extends State<SwipeToRemove> with SingleTickerProviderStateMixin {
  /// The offset of the child as a fraction of its width.
  late final AnimationController _offset = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );

  /// The distance between the finger and the point where it touched the screen.
  double _travel = 0.0;

  /// The part of [_travel] that was necessary to be recognized as a swipe.
  double _slop = 0.0;

  /// The horizontal position where the finger touched the screen.
  double _downX = 0.0;

  /// The width of the item.
  double _width = 0.0;

  /// Whether the system took over the current touch, e.g. for its own gestures.
  bool _isInterrupted = false;

  /// Whether the item was removed, but the list has not been updated yet.
  bool _isRemoved = false;

  /// Whether the item is going to be removed when the finger is lifted.
  bool _isArmed = false;

  /// 1 if items are swiped to the right, -1 if they are swiped to the left.
  double get _direction => Directionality.of(context) == TextDirection.ltr ? 1.0 : -1.0;

  @override
  void didUpdateWidget(SwipeToRemove oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isRemoved) {
      // the list changed and this state is now used for another item
      _isRemoved = false;
      _isArmed = false;
      _offset.value = 0.0;
    }
  }

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  void _onStart(DragStartDetails details) {
    _width = context.size!.width;
    _travel = (details.globalPosition.dx - _downX) * _direction;
    _slop = max(_travel, 0.0);
    _isInterrupted = false;
    _offset.stop();
  }

  void _onUpdate(DragUpdateDetails details) {
    _travel += details.primaryDelta! * _direction;
    // without the slop, so that the item does not jump when the swipe is recognized
    _offset.value = (_travel - _slop) / _width;

    final isArmed = _travel >= SwipeToRemove.threshold * _width;
    if (isArmed != _isArmed) {
      if (isArmed) HapticFeedback.mediumImpact();
      setState(() => _isArmed = isArmed);
    }
  }

  void _onEnd(DragEndDetails details) {
    if (_isArmed && !_isInterrupted) {
      setState(() => _isRemoved = true);
      widget.onRemove();
    } else {
      // slide the item back to its place
      _offset.reverse();
      setState(() => _isArmed = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // make room for the undo button until the list is updated
    if (_isRemoved) return const SizedBox(width: double.infinity);

    final gestures = <Type, GestureRecognizerFactory>{
      if (widget.enabled)
        _SwipeGestureRecognizer: GestureRecognizerFactoryWithHandlers<_SwipeGestureRecognizer>(
          () => _SwipeGestureRecognizer(debugOwner: this),
          (recognizer) => recognizer
            ..direction = _direction
            ..systemGestureInsets = MediaQuery.systemGestureInsetsOf(context)
            ..screenWidth = MediaQuery.sizeOf(context).width
            ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
            ..onDown = ((details) => _downX = details.globalPosition.dx)
            ..onStart = _onStart
            ..onUpdate = _onUpdate
            ..onEnd = _onEnd,
        ),
    };

    return Listener(
      // a drag that is interrupted by the system is reported like a regular end of the drag
      onPointerCancel: (_) => _isInterrupted = true,
      child: RawGestureDetector(
        gestures: gestures,
        child: AnimatedBuilder(
          animation: _offset,
          child: widget.child,
          builder: (context, child) => Stack(
            children: [
              if (_offset.value > 0.0)
                Positioned.fill(
                  child: ClipRect(
                    clipper: _RevealClipper(_offset.value, Directionality.of(context)),
                    child: _Background(
                      icon: widget.icon,
                      progress: (_offset.value + _slop / _width) / SwipeToRemove.threshold,
                      isArmed: _isArmed,
                    ),
                  ),
                ),
              FractionalTranslation(
                translation: Offset(_offset.value * _direction, 0.0),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows what is going to happen when the finger is lifted.
class _Background extends StatelessWidget {
  const _Background({
    Key? key,
    required this.icon,
    required this.progress,
    required this.isArmed,
  }) : super(key: key);

  /// Limits the red color as long as the threshold is not reached.
  static const double maxTint = 0.7;

  /// Breaks the text into two lines, so that it is readable early during the swipe.
  static const double maxTextWidth = 124.0;

  final IconData icon;

  /// How much of the necessary distance is done, from 0 to 1.
  final double progress;
  final bool isArmed;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context)!;

    return Container(
      // gets more and more red, but the full color is only shown if the item is going to be removed
      color: isArmed ? RED : Color.lerp(DARK4, RED, maxTint * progress.clamp(0.0, 1.0)),
      padding: const EdgeInsets.symmetric(horizontal: HORIZONTAL_PADDING),
      child: Row(
        children: [
          AnimatedScale(
            scale: isArmed ? 1.25 : 1.0,
            duration: const Duration(milliseconds: 100),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 12.0),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxTextWidth),
            child: Text(
              isArmed ? l10n.releaseToRemove : l10n.swipeFurtherToRemove,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Restricts the background to the area that is not covered by the moved item.
class _RevealClipper extends CustomClipper<Rect> {
  const _RevealClipper(this.fraction, this.textDirection);

  final double fraction;
  final TextDirection textDirection;

  @override
  Rect getClip(Size size) {
    final width = size.width * fraction;
    return textDirection == TextDirection.ltr
        ? Rect.fromLTWH(0.0, 0.0, width, size.height)
        : Rect.fromLTWH(size.width - width, 0.0, width, size.height);
  }

  @override
  bool shouldReclip(_RevealClipper oldClipper) =>
      oldClipper.fraction != fraction || oldClipper.textDirection != textDirection;
}

/// Recognizes horizontal drags in one [direction] only and is less eager than the regular
/// recognizer, so that a vertical scroll view wins if the finger is moved diagonally.
class _SwipeGestureRecognizer extends HorizontalDragGestureRecognizer {
  _SwipeGestureRecognizer({Object? debugOwner}) : super(debugOwner: debugOwner);

  double direction = 1.0;
  double screenWidth = double.infinity;
  EdgeInsets systemGestureInsets = EdgeInsets.zero;

  @override
  bool isPointerAllowed(PointerEvent event) {
    final x = event.position.dx;
    if (x < systemGestureInsets.left || x > screenWidth - systemGestureInsets.right) return false;
    return super.isPointerAllowed(event);
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    return globalDistanceMoved * direction > 2 * computeHitSlop(pointerDeviceKind, gestureSettings);
  }
}
