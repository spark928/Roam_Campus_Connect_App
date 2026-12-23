import 'package:flutter/material.dart';

class ActivityPillMenu extends StatefulWidget {
  final ValueChanged<String> onSelected;

  const ActivityPillMenu({
    super.key,
    required this.onSelected,
  });

  @override
  State<ActivityPillMenu> createState() => _ActivityPillMenuState();
}

class _ActivityPillMenuState extends State<ActivityPillMenu> {
  bool _isExpanded = false;

  static const double width = 50;
  static const double closedHeight = 50;
  static const double expandedHeight = 154;

  void _select(String type) {
    setState(() => _isExpanded = false);
    widget.onSelected(type);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      width: width,
      height: _isExpanded ? expandedHeight : closedHeight,
      decoration: BoxDecoration(
        color: const Color.fromARGB(113, 53, 148, 102),
        borderRadius: BorderRadius.circular(width / 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Main + button
          Positioned(
            top: 0,
            left: 0,
            child: SizedBox(
              width: width,
              height: closedHeight,
              child: IconButton(
                onPressed: () {
                  setState(() {
                    _isExpanded = !_isExpanded;
                  });
                },
                icon: AnimatedRotation(
                  turns: _isExpanded ? 0.125 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: const Icon(
                    Icons.add,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ),
          ),

          // Event option
          Positioned(
            top: 58,
            left: 5,
            child: _option(
              Icons.event,
              'Event',
              () => _select('event'),
            ),
          ),

          // Hangout option
          Positioned(
            top: 106,
            left: 5,
            child: _option(
              Icons.groups,
              'Hangout',
              () => _select('hangout'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _option(
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return AnimatedOpacity(
      opacity: _isExpanded ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: IgnorePointer(
        ignoring: !_isExpanded,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Tooltip(
              message: label,
              child: Icon(
                icon,
                color: Colors.white,
                size: 21,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
