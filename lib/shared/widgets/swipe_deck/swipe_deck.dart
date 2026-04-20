import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/services/haptic_service.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/theme/app_colors.dart';
import 'swipe_deck_overlays.dart';

/// Direction a card was swiped in.
enum SwipeDirection { left, right }

/// Programmatic controller for [SwipeDeck]. Lets the parent trigger animated
/// swipes from buttons (FAB Like/Skip) so they look identical to a gesture
/// swipe instead of popping the card.
class SwipeDeckController {
  _SwipeDeckState? _state;

  void _attach(_SwipeDeckState state) => _state = state;
  void _detach(_SwipeDeckState state) {
    if (identical(_state, state)) _state = null;
  }

  /// Animate the current card off to the right (Like).
  Future<void> swipeRight() async => _state?._programmaticSwipe(SwipeDirection.right);

  /// Animate the current card off to the left (Skip).
  Future<void> swipeLeft() async => _state?._programmaticSwipe(SwipeDirection.left);

  bool get isAnimating => _state?._isAnimating ?? false;
}

/// Generic Tinder-style swipe deck. Renders two cards (front + back) with a
/// gesture-driven front card and a scale/opacity back card that promotes when
/// the index advances. Cards are keyed by [itemKey] so Flutter rebuilds them
/// fresh on every advance, which avoids the "floating card" bug where a new
/// card would inherit the previous card's transform.
class SwipeDeck<T> extends StatefulWidget {
  const SwipeDeck({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.itemKey,
    required this.cardBuilder,
    required this.onSwipeRight,
    required this.onSwipeLeft,
    this.onTap,
    this.canSwipeRight,
    this.canSwipeLeft,
    this.onSwipeRejected,
    this.controller,
    this.likeLabel = 'CONECTAR',
    this.skipLabel = 'SKIP',
    this.padding = const EdgeInsets.all(4),
  });

  final List<T> items;
  final int currentIndex;
  final Object Function(T item) itemKey;
  final Widget Function(BuildContext context, T item) cardBuilder;
  final void Function(T item) onSwipeRight;
  final void Function(T item) onSwipeLeft;
  final void Function(T item)? onTap;
  // Pre-swipe veto. Return false to abort the swipe (card snaps back). Lets
  // the parent enforce premium gates before the exit animation plays.
  final bool Function(T item)? canSwipeRight;
  final bool Function(T item)? canSwipeLeft;
  final void Function(T item, SwipeDirection direction)? onSwipeRejected;
  final SwipeDeckController? controller;
  final String likeLabel;
  final String skipLabel;
  final EdgeInsets padding;

  @override
  State<SwipeDeck<T>> createState() => _SwipeDeckState<T>();
}

class _SwipeDeckState<T> extends State<SwipeDeck<T>>
    with TickerProviderStateMixin {
  Offset _dragOffset = Offset.zero;
  bool _crossedThreshold = false;
  bool _isAnimating = false;
  Offset _dragStartOffset = Offset.zero;

  late AnimationController _controller;
  late Animation<Offset> _animation;
  // Promotion animation for the back card when the deck advances.
  late AnimationController _promoteController;
  final _soundService = SoundService();

  static const double _swipeThreshold = 120.0;
  static const double _maxRotation = 0.18;
  static const Duration _exitDuration = Duration(milliseconds: 220);
  static const Duration _snapBackDuration = Duration(milliseconds: 380);
  static const Duration _promoteDuration = Duration(milliseconds: 240);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _exitDuration);
    _animation = Tween<Offset>(begin: Offset.zero, end: Offset.zero)
        .animate(_controller);
    _controller.addListener(() {
      if (!mounted) return;
      setState(() => _dragOffset = _animation.value);
    });
    _promoteController = AnimationController(
      vsync: this,
      duration: _promoteDuration,
      value: 1.0,
    );
    widget.controller?._attach(this);
  }

  @override
  void didUpdateWidget(covariant SwipeDeck<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller?._detach(this);
      widget.controller?._attach(this);
    }
    // External index change (parent advanced after API call, undo, refresh).
    // Reset transient state so the new front card never inherits the previous
    // card's offset/rotation, and play a quick scale-in promotion on it.
    if (widget.currentIndex != oldWidget.currentIndex) {
      _controller.stop();
      _controller.reset();
      _dragOffset = Offset.zero;
      _crossedThreshold = false;
      _isAnimating = false;
      _promoteController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    _controller.dispose();
    _promoteController.dispose();
    super.dispose();
  }

  void _onPanStart(DragStartDetails details) {
    if (_isAnimating) return;
    _dragStartOffset = _dragOffset;
    _controller.stop();
    HapticService.light();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_isAnimating) return;
    setState(() => _dragOffset += details.delta);

    if (!_crossedThreshold && _dragOffset.dx.abs() > _swipeThreshold) {
      _crossedThreshold = true;
      HapticService.medium();
    } else if (_crossedThreshold && _dragOffset.dx.abs() < _swipeThreshold) {
      _crossedThreshold = false;
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (_isAnimating) return;
    final velocity = details.velocity.pixelsPerSecond.dx;
    final shouldFly =
        _dragOffset.dx.abs() > _swipeThreshold || velocity.abs() > 600;

    if (shouldFly) {
      final isRight = _dragOffset.dx > 0 || velocity > 600;
      final direction = isRight ? SwipeDirection.right : SwipeDirection.left;
      if (!_canSwipe(direction)) {
        widget.onSwipeRejected?.call(
            widget.items[widget.currentIndex], direction);
        _snapBack();
        return;
      }
      _flyOff(direction);
    } else {
      _snapBack();
    }
  }

  bool _canSwipe(SwipeDirection direction) {
    if (widget.currentIndex >= widget.items.length) return false;
    final item = widget.items[widget.currentIndex];
    final check = direction == SwipeDirection.right
        ? widget.canSwipeRight
        : widget.canSwipeLeft;
    return check == null ? true : check(item);
  }

  void _onTap() {
    // Only treat as tap if the user did not drag the card meaningfully.
    final moved = (_dragOffset - _dragStartOffset).distance;
    if (moved > 6) return;
    if (widget.currentIndex >= widget.items.length) return;
    widget.onTap?.call(widget.items[widget.currentIndex]);
  }

  void _snapBack() {
    _controller.duration = _snapBackDuration;
    _animation = Tween<Offset>(begin: _dragOffset, end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: _SpringCurve()),
    );
    _controller.forward(from: 0);
  }

  Future<void> _programmaticSwipe(SwipeDirection direction) async {
    if (_isAnimating) return;
    if (widget.currentIndex >= widget.items.length) return;
    if (!_canSwipe(direction)) {
      widget.onSwipeRejected?.call(
          widget.items[widget.currentIndex], direction);
      return;
    }
    await _flyOff(direction);
  }

  Future<void> _flyOff(SwipeDirection direction) async {
    if (widget.currentIndex >= widget.items.length) return;
    setState(() => _isAnimating = true);

    final screenWidth = MediaQuery.of(context).size.width;
    final isRight = direction == SwipeDirection.right;
    final exitX = (isRight ? 1 : -1) * screenWidth * 1.4;
    final beginOffset = _dragOffset == Offset.zero
        ? Offset(isRight ? 40 : -40, 0)
        : _dragOffset;

    _controller.duration = _exitDuration;
    _animation = Tween<Offset>(
      begin: beginOffset,
      end: Offset(exitX, beginOffset.dy),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    if (isRight) {
      HapticService.like();
      _soundService.playLike();
    } else {
      HapticService.skip();
      _soundService.playSkip();
    }

    await _controller.forward(from: 0);
    if (!mounted) return;

    final swiped = widget.items[widget.currentIndex];
    if (isRight) {
      widget.onSwipeRight(swiped);
    } else {
      widget.onSwipeLeft(swiped);
    }
    // Parent will advance currentIndex; didUpdateWidget will reset state and
    // trigger the promotion animation. If the parent does NOT advance (e.g.,
    // premium gate rejected), reset locally so the same card stays interactive.
    if (mounted && widget.currentIndex < widget.items.length) {
      // Schedule a microtask so the parent's setState has time to run first.
      Future.microtask(() {
        if (!mounted) return;
        setState(() {
          _dragOffset = Offset.zero;
          _crossedThreshold = false;
          _isAnimating = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty || widget.currentIndex >= widget.items.length) {
      return const SizedBox.shrink();
    }

    final front = widget.items[widget.currentIndex];
    final back = widget.currentIndex < widget.items.length - 1
        ? widget.items[widget.currentIndex + 1]
        : null;

    final progress =
        (_dragOffset.dx.abs() / _swipeThreshold).clamp(0.0, 1.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Side directional gradient hint (subtle wash across the screen edges).
        Positioned.fill(
          child: IgnorePointer(
            child: SwipeDirectionalHint(
              progress: progress,
              isRight: _dragOffset.dx >= 0,
            ),
          ),
        ),

        // Back card (under the front, scales up with drag progress and
        // animates a quick promotion when the deck advances).
        if (back != null)
          AnimatedBuilder(
            animation: _promoteController,
            builder: (context, _) {
              final promote = Curves.easeOutCubic
                  .transform(_promoteController.value);
              final dragScale = 0.94 + (0.04 * progress);
              final dragOpacity = 0.65 + (0.30 * progress);
              // When promoting (just advanced), transition smoothly from the
              // "back" baseline to "front" before the next drag begins.
              final scale = dragScale + ((1 - dragScale) * (1 - promote));
              final opacity = (dragOpacity + ((1 - dragOpacity) * (1 - promote)))
                  .clamp(0.0, 1.0);
              return Positioned.fill(
                child: Padding(
                  padding: widget.padding,
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.scale(
                      scale: scale,
                      child: KeyedSubtree(
                        key: ValueKey(widget.itemKey(back)),
                        child: widget.cardBuilder(context, back),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

        // Front card (gesture target).
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            onTap: _onTap,
            child: Transform.translate(
              offset: _dragOffset,
              child: Transform.rotate(
                angle: (_dragOffset.dx / 800).clamp(-_maxRotation, _maxRotation),
                child: Padding(
                  padding: widget.padding,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      KeyedSubtree(
                        key: ValueKey(widget.itemKey(front)),
                        child: widget.cardBuilder(context, front),
                      ),
                      if (progress > 0.12)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: SwipeStampOverlay(
                              progress: progress,
                              isLike: _dragOffset.dx > 0,
                              likeLabel: widget.likeLabel,
                              skipLabel: widget.skipLabel,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Spring snap-back curve (damped sinusoid).
class _SpringCurve extends Curve {
  @override
  double transformInternal(double t) {
    const damping = 0.6;
    const frequency = 3.5;
    return 1 -
        math.pow(math.e, -damping * frequency * t) *
            math.cos(
                frequency * math.sqrt(1 - damping * damping) * t * math.pi);
  }
}

/// Convenience: a small chip showing remaining cards in the deck. Use it as
/// an overlay on the deck container.
class DeckCounterChip extends StatelessWidget {
  const DeckCounterChip({
    super.key,
    required this.remaining,
    required this.total,
  });

  final int remaining;
  final int total;

  @override
  Widget build(BuildContext context) {
    if (total == 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.accentCoral,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$remaining / $total',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
