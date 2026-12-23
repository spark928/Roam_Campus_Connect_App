import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: LiquidGlassDemo(),
    ),
  );
}

class LiquidGlassDemo extends StatefulWidget {
  const LiquidGlassDemo({super.key});

  @override
  State<LiquidGlassDemo> createState() => _LiquidGlassDemoState();
}

class _LiquidGlassDemoState extends State<LiquidGlassDemo> {
  int _selectedIndex = 0;

  final List<NavItemData> _items = const [
    NavItemData(icon: Icons.home_rounded, label: 'Home'),
    NavItemData(icon: Icons.grid_view_rounded, label: 'New'),
    NavItemData(icon: Icons.sensors_rounded, label: 'Radio'),
    NavItemData(icon: Icons.library_music_rounded, label: 'Library'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      extendBody: true,
      body: Stack(
        children: [
          // Background content to demonstrate glass refraction/blur
          ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 60, 20, 120),
            itemCount: 15,
            itemBuilder: (context, index) => Container(
              height: 80,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: index.isEven
                    ? Colors.white
                    : const Color(0xFFFF2D55).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.center,
              child: Text(
                '${_items[_selectedIndex].label} Content Item ${index + 1}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF3A3A3C),
                ),
              ),
            ),
          ),
          // Floating Liquid Glass Tab Bar
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 32, left: 20, right: 20),
              child: AppleLiquidTabBar(
                items: _items,
                currentIndex: _selectedIndex,
                onTap: (index) => setState(() => _selectedIndex = index),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class NavItemData {
  final IconData icon;
  final String label;
  const NavItemData({required this.icon, required this.label});
}

class AppleLiquidTabBar extends StatefulWidget {
  final List<NavItemData> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Color activeColor;

  const AppleLiquidTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.activeColor = const Color(0xFFFA2D48), // Apple Music Red
  });

  @override
  State<AppleLiquidTabBar> createState() => _AppleLiquidTabBarState();
}

class _AppleLiquidTabBarState extends State<AppleLiquidTabBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _positionAnim;
  double _currentPosition = 0.0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _currentPosition = widget.currentIndex.toDouble();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _positionAnim = AlwaysStoppedAnimation(_currentPosition);
  }

  @override
  void didUpdateWidget(covariant AppleLiquidTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex && !_isDragging) {
      _animateTo(widget.currentIndex.toDouble());
    }
  }

  void _animateTo(double target) {
    _positionAnim =
        Tween<double>(
          begin: _currentPosition,
          end: target,
        ).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Curves.easeOutBack, // Subtle Apple-style spring bounce
          ),
        );
    _controller.forward(from: 0).then((_) {
      _currentPosition = target;
    });
  }

  void _handleDragUpdate(DragUpdateDetails details, double tabWidth) {
    setState(() {
      _isDragging = true;
      _currentPosition = (_currentPosition + details.delta.dx / tabWidth).clamp(
        0.0,
        (widget.items.length - 1).toDouble(),
      );
      _positionAnim = AlwaysStoppedAnimation(_currentPosition);
    });

    final nearestIndex = _currentPosition.round();
    if (nearestIndex != widget.currentIndex) {
      HapticFeedback.selectionClick();
      widget.onTap(nearestIndex);
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    setState(() => _isDragging = false);
    _animateTo(widget.currentIndex.toDouble());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double barHeight = 72.0;
    const double bubbleOverflow =
        8.0; // Makes the active lens slightly taller like the photo

    return LayoutBuilder(
      builder: (context, constraints) {
        final double totalWidth = constraints.maxWidth.clamp(280.0, 400.0);
        final double tabWidth = totalWidth / widget.items.length;

        return GestureDetector(
          onHorizontalDragUpdate: (d) => _handleDragUpdate(d, tabWidth),
          onHorizontalDragEnd: _handleDragEnd,
          child: SizedBox(
            width: totalWidth,
            height: barHeight + bubbleOverflow,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final double pos = _isDragging
                    ? _currentPosition
                    : _positionAnim.value;

                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    // 1. Main Frosted Glass Pill Background
                    ClipRRect(
                      borderRadius: BorderRadius.circular(barHeight / 2),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                        child: Container(
                          height: barHeight,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(barHeight / 2),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.9),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 2. Raised Liquid Glass Droplet Indicator
                    Positioned(
                      left: (pos * tabWidth) - 4,
                      child: Transform.scale(
                        scale: _isDragging ? 1.06 : 1.0,
                        child: Container(
                          width: tabWidth + 8,
                          height: barHeight + bubbleOverflow,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              (barHeight + bubbleOverflow) / 2,
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.white.withValues(alpha: 0.95),
                                Colors.white.withValues(alpha: 0.65),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white,
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 3. Tab Icons & Labels
                    SizedBox(
                      height: barHeight,
                      child: Row(
                        children: List.generate(widget.items.length, (index) {
                          final item = widget.items[index];
                          // Smoothly interpolate color & scale based on lens proximity
                          final double distance = (pos - index).abs();
                          final double t = (1.0 - distance).clamp(0.0, 1.0);
                          final Color itemColor = Color.lerp(
                            const Color(0xFF48484A),
                            widget.activeColor,
                            t,
                          )!;

                          return Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.lightImpact();
                                widget.onTap(index);
                              },
                              child: Transform.scale(
                                scale: 1.0 + (0.06 * t),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      item.icon,
                                      size: 26,
                                      color: itemColor,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      item.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: t > 0.5
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: itemColor,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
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
