import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class RoamNavigationBar extends StatefulWidget {
  const RoamNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const destinations = [
    (Icons.map_outlined, 'World'),
    (Icons.explore_outlined, 'Discover'),
    (Icons.chat_bubble_outline_rounded, 'Chats'),
    (Icons.person_outline_rounded, 'Profile'),
  ];

  @override
  State<RoamNavigationBar> createState() => _RoamNavigationBarState();
}

class _RoamNavigationBarState extends State<RoamNavigationBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _positionAnimation;

  double _currentPosition = 0;
  bool _isDragging = false;
  int _lastDragIndex = 0;

  @override
  void initState() {
    super.initState();

    _currentPosition = widget.selectedIndex.toDouble();
    _lastDragIndex = widget.selectedIndex;

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _positionAnimation = AlwaysStoppedAnimation<double>(_currentPosition);
  }

  @override
  void didUpdateWidget(covariant RoamNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.selectedIndex != widget.selectedIndex && !_isDragging) {
      _animateTo(widget.selectedIndex.toDouble());
    }
  }

  // LIQUID SLIDE ANIMATION
  void _animateTo(double target) {
    final begin = _positionAnimation.value;

    _currentPosition = begin;

    _positionAnimation =
        Tween<double>(
          begin: begin,
          end: target,
        ).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Curves.easeOutBack,
          ),
        );

    _controller.forward(from: 0);
  }

  // START DRAGGING
  void _handleDragStart(DragStartDetails details) {
    _currentPosition = _positionAnimation.value;
    _controller.stop();

    setState(() {
      _isDragging = true;
      _lastDragIndex = widget.selectedIndex;
    });
  }

  // MOVE THE GLASS BUBBLE
  void _handleDragUpdate(
    DragUpdateDetails details,
    double tabWidth,
  ) {
    final maxIndex = (RoamNavigationBar.destinations.length - 1).toDouble();

    setState(() {
      _currentPosition = (_currentPosition + details.delta.dx / tabWidth)
          .clamp(0.0, maxIndex)
          .toDouble();

      _positionAnimation = AlwaysStoppedAnimation<double>(_currentPosition);
    });

    final nearestIndex = _currentPosition.round();

    if (nearestIndex != _lastDragIndex) {
      _lastDragIndex = nearestIndex;

      HapticFeedback.selectionClick();
      widget.onDestinationSelected(nearestIndex);
    }
  }

  // FINISH DRAGGING
  void _handleDragEnd(DragEndDetails details) {
    setState(() {
      _isDragging = false;
    });

    _animateTo(widget.selectedIndex.toDouble());
  }

  void _handleDragCancel() {
    setState(() {
      _isDragging = false;
    });

    _animateTo(widget.selectedIndex.toDouble());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double barHeight = 72;
    const double bubbleOverflow = 8;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double totalWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 340;

        final double tabWidth =
            totalWidth / RoamNavigationBar.destinations.length;

        return GestureDetector(
          onHorizontalDragStart: _handleDragStart,
          onHorizontalDragUpdate: (details) {
            _handleDragUpdate(details, tabWidth);
          },
          onHorizontalDragEnd: _handleDragEnd,
          onHorizontalDragCancel: _handleDragCancel,
          child: SizedBox(
            width: totalWidth,
            height: barHeight + bubbleOverflow,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final double position =
                    (_isDragging ? _currentPosition : _positionAnimation.value)
                        .clamp(
                          0.0,
                          (RoamNavigationBar.destinations.length - 1)
                              .toDouble(),
                        )
                        .toDouble();

                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    // MAIN SMOKED GLASS BACKGROUND
                    Positioned(
                      left: 0,
                      right: 0,
                      top: bubbleOverflow / 2,
                      height: barHeight,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(40),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(
                            sigmaX: 26,
                            sigmaY: 26,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  const Color(
                                    0xFF343A42,
                                  ).withValues(alpha: 0.48),
                                  const Color(
                                    0xFF171B20,
                                  ).withValues(alpha: 0.38),
                                  const Color(
                                    0xFF292E35,
                                  ).withValues(alpha: 0.44),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(40),
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: 0.19,
                                ),
                                width: 1.1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.32,
                                  ),
                                  blurRadius: 28,
                                  offset: const Offset(0, 9),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // MOVING LIQUID GLASS BUBBLE
                    Positioned(
                      left: (position * tabWidth) - 4,
                      top: 0,
                      bottom: 0,
                      width: tabWidth + 8,
                      child: Transform.scale(
                        scale: _isDragging ? 1.045 : 1,
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                const Color(0xFF747E88).withValues(alpha: 0.35),
                                const Color(0xFF454D56).withValues(alpha: 0.29),
                                const Color(0xFF252B32).withValues(alpha: 0.40),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(40),
                            border: Border.all(
                              color: Colors.white.withValues(
                                alpha: 0.25,
                              ),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: 0.18,
                                ),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                              BoxShadow(
                                color: Colors.white.withValues(
                                  alpha: 0.06,
                                ),
                                blurRadius: 5,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // ICONS AND LABELS
                    Positioned(
                      left: 0,
                      right: 0,
                      top: bubbleOverflow / 2,
                      height: barHeight,
                      child: Row(
                        children: List.generate(
                          RoamNavigationBar.destinations.length,
                          (index) {
                            final destination =
                                RoamNavigationBar.destinations[index];

                            // Smoothly react to the moving bubble.
                            final distance = (position - index).abs();

                            final double t = (1.0 - distance).clamp(0.0, 1.0);

                            final iconColor = Color.lerp(
                              const Color(0xFFADB4BC),
                              const Color(0xFFFFFFFF),
                              t,
                            )!;

                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  widget.onDestinationSelected(index);
                                },
                                child: Transform.scale(
                                  scale: 1.0 + (0.065 * t),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        destination.$1,
                                        size: 25,
                                        color: iconColor,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        destination.$2,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: t > 0.5
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: iconColor,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
