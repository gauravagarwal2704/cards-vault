import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/app_motion.dart';

class SwipeableCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onShare;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;
  final double cardWidth;
  final double cardHeight;
  final Axis axis;
  final bool reduceMotion;
  final ValueChanged<double>? onRevealChanged;

  const SwipeableCard({
    super.key,
    required this.child,
    this.onShare,
    this.onDelete,
    this.onEdit,
    required this.cardWidth,
    required this.cardHeight,
    this.axis = Axis.horizontal,
    this.reduceMotion = false,
    this.onRevealChanged,
  });

  @override
  State<SwipeableCard> createState() => _SwipeableCardState();
}

class _SwipeableCardState extends State<SwipeableCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  double _dragOffset = 0.0;
  bool _isDragging = false;
  static const double _maxSwipeOffset = -0.75; // 75% off-screen (25% visible)

  double get _swipeProgress => (_dragOffset / _maxSwipeOffset).clamp(0.0, 1.0);
  bool get _showActions => _dragOffset < -0.1;

  bool get _horizontal => widget.axis == Axis.horizontal;
  double get _extent => _horizontal ? widget.cardWidth : widget.cardHeight;
  bool get _reduceMotion =>
      widget.reduceMotion || AppMotion.reduceMotion(context);

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController.unbounded(vsync: this, value: 0);
    _animationController.addListener(() {
      if (!mounted || _isDragging) return;
      _updateDragOffset(_animationController.value);
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails details) {
    _isDragging = true;
    _animationController.stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_isDragging) return;

    final delta = (details.primaryDelta ?? 0) / _extent;
    _updateDragOffset((_dragOffset + delta).clamp(_maxSwipeOffset, 0.0));
  }

  void _updateDragOffset(double offset) {
    if (offset == _dragOffset) return;
    setState(() => _dragOffset = offset);
    widget.onRevealChanged?.call(_showActions ? _swipeProgress : 0);
  }

  void _onDragEnd(DragEndDetails details) {
    _isDragging = false;

    final velocity = details.primaryVelocity ?? 0;

    if (_dragOffset < -0.2 || velocity < -500) {
      // Snap to open position
      _animateToOffset(_maxSwipeOffset, velocity: velocity / _extent);
    } else {
      // Snap back to closed position
      _animateToOffset(0.0, velocity: velocity / _extent);
    }
  }

  void _animateToOffset(double target, {double velocity = 0}) {
    _animationController.stop();

    if (_reduceMotion) {
      _animationController.value = target;
      return;
    }

    _animationController.value = _dragOffset;
    _animationController.animateWith(
      SpringSimulation(
        AppMotion.actionSpring,
        _dragOffset,
        target,
        velocity.clamp(-6.0, 6.0).toDouble(),
      ),
    );
  }

  void _cancelDrag() {
    _isDragging = false;
    _closeSwipe();
  }

  void _closeSwipe() {
    _animateToOffset(0.0);
  }

  void _handleShare() {
    _closeSwipe();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) widget.onShare?.call();
    });
  }

  void _handleDelete() {
    _closeSwipe();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) widget.onDelete?.call();
    });
  }

  void _handleEdit() {
    _closeSwipe();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) widget.onEdit?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragStart: _horizontal ? _onDragStart : null,
      onHorizontalDragUpdate: _horizontal ? _onDragUpdate : null,
      onHorizontalDragEnd: _horizontal ? _onDragEnd : null,
      onHorizontalDragCancel: _horizontal ? _cancelDrag : null,
      onVerticalDragStart: _horizontal ? null : _onDragStart,
      onVerticalDragUpdate: _horizontal ? null : _onDragUpdate,
      onVerticalDragEnd: _horizontal ? null : _onDragEnd,
      onVerticalDragCancel: _horizontal ? null : _cancelDrag,
      onTap: _showActions ? _closeSwipe : null,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Card with transform
          Transform(
            alignment: Alignment.center,
            transform: _buildTransformMatrix(),
            child: widget.child,
          ),
          if (_showActions) _buildActionButtons(_swipeProgress),
        ],
      ),
    );
  }

  Matrix4 _buildTransformMatrix() {
    final distance = _dragOffset * _extent;
    final transform = Matrix4.identity();
    if (!_reduceMotion) transform.setEntry(3, 2, 0.001);
    transform.translateByDouble(
      _horizontal ? distance : 0,
      _horizontal ? 0 : distance,
      0,
      1,
    );
    if (_reduceMotion) return transform;

    final angle = _dragOffset * .4;
    if (_horizontal) {
      transform.rotateY(angle);
    } else {
      transform.rotateX(-angle);
    }
    return transform
      ..scaleByDouble((1 + _dragOffset * .05).clamp(.95, 1), 1, 1, 1);
  }

  Widget _buildActionButtons(double progress) {
    return Positioned.fill(
      child: ClipRect(
        clipper: _SwipeReveal(
          axis: widget.axis,
          fraction: -_maxSwipeOffset * progress,
        ),
        child: Padding(
          padding: _horizontal
              ? EdgeInsets.only(left: widget.cardWidth * (1 + _maxSwipeOffset))
              : EdgeInsets.only(top: widget.cardHeight * (1 + _maxSwipeOffset)),
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gap = 8.0;
              final size = math.min(
                52.0,
                math.min(
                  constraints.maxHeight,
                  (constraints.maxWidth - 2 * gap) / 3,
                ),
              );
              if (size <= 0) return const SizedBox.shrink();
              return Center(
                child: Opacity(
                  opacity: progress,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildActionButton(
                        Icons.share_outlined,
                        'Share',
                        size,
                        _handleShare,
                      ),
                      const SizedBox(width: gap),
                      _buildActionButton(
                        Icons.delete_outline,
                        'Delete',
                        size,
                        _handleDelete,
                      ),
                      const SizedBox(width: gap),
                      _buildActionButton(
                        Icons.edit_outlined,
                        'Edit',
                        size,
                        _handleEdit,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    IconData icon,
    String label,
    double size,
    VoidCallback onTap,
  ) => SizedBox.square(
    dimension: size,
    child: IconButton.outlined(
      tooltip: label,
      icon: Icon(icon),
      iconSize: math.min(26, size * .65),
      color: Theme.of(context).colorScheme.onSurface,
      style: IconButton.styleFrom(
        side: BorderSide(color: Theme.of(context).colorScheme.outline),
        shape: const CircleBorder(),
      ),
      padding: EdgeInsets.zero,
      onPressed: onTap,
    ),
  );
}

/// Reveal the action tray only in the area uncovered by the swipe.
class _SwipeReveal extends CustomClipper<Rect> {
  const _SwipeReveal({required this.axis, required this.fraction});

  final Axis axis;
  final double fraction;

  @override
  Rect getClip(Size size) => switch (axis) {
    Axis.horizontal => Rect.fromLTRB(
      size.width * (1 - fraction),
      0,
      size.width,
      size.height,
    ),
    Axis.vertical => Rect.fromLTRB(
      0,
      size.height * (1 - fraction),
      size.width,
      size.height,
    ),
  };

  @override
  bool shouldReclip(_SwipeReveal oldClipper) =>
      oldClipper.axis != axis || oldClipper.fraction != fraction;
}
