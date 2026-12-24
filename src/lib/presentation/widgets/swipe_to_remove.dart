import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';

import '../state/settings_store.dart';
import '../theming.dart';

/// Lets the user remove a list item by deliberately swiping it to the side.
///
/// This is used instead of a [Dismissible], because that dismisses an item on every fast enough
/// fling, no matter how short it is and how high the threshold is set. Here, only the distance
/// between touching and releasing the screen counts, never the speed.
///
/// Vertical scrolling takes precedence when the finger is moved diagonally, and touches starting in
/// the area of the system's back gestures are ignored. The directions can be disabled in the
/// settings.
class SwipeToRemove extends StatefulWidget {
  const SwipeToRemove({
    Key? key,
    required this.child,
    required this.onRemove,
    this.icon = Icons.playlist_remove_rounded,
    this.enabled = true,
    this.isRestored = false,
  }) : super(key: key);

  /// The fraction of the item's width the finger has to travel.
  static const double threshold = 0.5;

  final Widget child;
  final VoidCallback onRemove;
  final IconData icon;
  final bool enabled;

  /// Whether the item was just put back into the list. It appears like a removal in reverse and is
  /// highlighted until this is false again.
  final bool isRestored;

  @override
  State<SwipeToRemove> createState() => _SwipeToRemoveState();
}

class _SwipeToRemoveState extends State<SwipeToRemove> with TickerProviderStateMixin {
  /// How far the item is moved to the side as a fraction of its width.
  late final AnimationController _offset = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );

  /// The height of the item as a fraction of its regular height.
  late final AnimationController _height = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: widget.isRestored ? 0.0 : 1.0,
  );

  /// 1 if the item is swiped to the right, -1 if it is swiped to the left.
  double _direction = 1.0;

  /// The distance between the finger and the point where it touched the screen.
  double _travel = 0.0;

  /// The part of [_travel] that was necessary to be recognized as a swipe.
  double _slop = 0.0;

  /// The horizontal position where the finger touched the screen.
  double _downX = 0.0;

  /// The width of the item.
  double _width = 1.0;

  /// Whether the system took over the current touch, e.g. for its own gestures.
  bool _isInterrupted = false;

  /// Whether the item is going to be removed when the finger is lifted.
  bool _isArmed = false;

  /// Whether the finger was lifted and the item is about to disappear.
  bool _isRemoving = false;

  @override
  void initState() {
    super.initState();
    if (widget.isRestored) _height.forward();
  }

  @override
  void didUpdateWidget(SwipeToRemove oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_height.isDismissed) {
      // the item was removed and this state is now used for another one
      _isRemoving = false;
      _isArmed = false;
      _offset.value = 0.0;
      _height.value = 1.0;
    }
  }

  @override
  void dispose() {
    _offset.dispose();
    _height.dispose();
    super.dispose();
  }

  void _onStart(DragStartDetails details) {
    final distance = details.globalPosition.dx - _downX;
    _direction = distance < 0.0 ? -1.0 : 1.0;
    _travel = distance.abs();
    _slop = _travel;
    _width = context.size!.width;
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
      _remove();
    } else {
      // slide the item back to its place
      _offset.reverse();
      setState(() => _isArmed = false);
    }
  }

  /// Move the item out of the screen, close the gap and remove it from the list.
  Future<void> _remove() async {
    setState(() => _isRemoving = true);
    await _offset.forward();
    await _height.reverse();
    widget.onRemove();
  }

  @override
  Widget build(BuildContext context) {
    final settingsStore = GetIt.I<SettingsStore>();

    return Observer(
      builder: (context) {
        final canSwipe = widget.enabled && !_isRemoving;
        final canSwipeLeft = (settingsStore.swipeLeftToRemoveStream.value ?? true) && canSwipe;
        final canSwipeRight = (settingsStore.swipeRightToRemoveStream.value ?? true) && canSwipe;

        final gestures = <Type, GestureRecognizerFactory>{
          if (canSwipeLeft || canSwipeRight)
            _SwipeGestureRecognizer: GestureRecognizerFactoryWithHandlers<_SwipeGestureRecognizer>(
              () => _SwipeGestureRecognizer(debugOwner: this),
              (recognizer) => recognizer
                ..canSwipeLeft = canSwipeLeft
                ..canSwipeRight = canSwipeRight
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
            behavior: HitTestBehavior.opaque,
            child: _buildItem(),
          ),
        );
      },
    );
  }

  Widget _buildItem() {
    return SizeTransition(
      sizeFactor: _height,
      child: AnimatedBuilder(
        animation: _offset,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 700),
          color: LIGHT1.withValues(alpha: widget.isRestored ? 0.6 : 0.0),
          // list tiles draw their touch effects on the closest Material
          child: Material(type: MaterialType.transparency, child: widget.child),
        ),
        builder: (context, child) => Stack(
          children: [
            if (_offset.value > 0.0)
              Positioned.fill(
                child: ClipRect(
                  clipper: _RevealClipper(_offset.value * _direction),
                  child: _Background(
                    icon: widget.icon,
                    progress: _travel / (SwipeToRemove.threshold * _width),
                    isArmed: _isArmed,
                    isOnLeft: _direction > 0.0,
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
    required this.isOnLeft,
  }) : super(key: key);

  /// Limits the red color as long as the threshold is not reached.
  static const double maxTint = 0.5;

  /// Breaks the text into two lines, so that it is readable early during the swipe.
  static const double maxTextWidth = 124.0;

  final IconData icon;

  /// How much of the necessary distance is done, from 0 to 1.
  final double progress;
  final bool isArmed;

  /// Whether the icon and the text are on the left or on the right side of the item.
  final bool isOnLeft;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context)!;
    // stays dark at first and gets brighter towards the threshold
    final tint = maxTint * Curves.easeInQuad.transform(progress.clamp(0.0, 1.0));

    return Container(
      // the step to the full color shows that the item is going to be removed
      color: isArmed ? RED : Color.lerp(DARK_RED, RED, tint),
      padding: const EdgeInsets.symmetric(horizontal: HORIZONTAL_PADDING),
      child: Row(
        textDirection: isOnLeft ? TextDirection.ltr : TextDirection.rtl,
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
              textAlign: isOnLeft ? TextAlign.left : TextAlign.right,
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
  const _RevealClipper(this.offset);

  /// The offset of the item as a fraction of its width, negative if it is moved to the left.
  final double offset;

  @override
  Rect getClip(Size size) => offset > 0.0
      ? Rect.fromLTRB(0.0, 0.0, size.width * offset, size.height)
      : Rect.fromLTRB(size.width * (1.0 + offset), 0.0, size.width, size.height);

  @override
  bool shouldReclip(_RevealClipper oldClipper) => oldClipper.offset != offset;
}

/// Recognizes horizontal drags in the enabled directions only and is less eager than the regular
/// recognizer, so that a vertical scroll view wins if the finger is moved diagonally.
class _SwipeGestureRecognizer extends HorizontalDragGestureRecognizer {
  _SwipeGestureRecognizer({Object? debugOwner}) : super(debugOwner: debugOwner);

  bool canSwipeLeft = true;
  bool canSwipeRight = true;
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
    final distance = globalDistanceMoved;
    if (distance > 0.0 ? !canSwipeRight : !canSwipeLeft) return false;
    return distance.abs() > 2 * computeHitSlop(pointerDeviceKind, gestureSettings);
  }
}
