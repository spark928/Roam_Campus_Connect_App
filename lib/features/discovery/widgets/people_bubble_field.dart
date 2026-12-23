import 'dart:math' as math;
import 'package:flutter/material.dart';

class PeopleBubbleField extends StatefulWidget {
  const PeopleBubbleField({super.key});

  @override
  State<PeopleBubbleField> createState() => _PeopleBubbleFieldState();
}

class _PeopleBubbleFieldState extends State<PeopleBubbleField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  final List<Map<String, dynamic>> people = [
    {'name': 'Aarav', 'initial': 'A', 'size': 90.0},
    {'name': 'Ananya', 'initial': 'A', 'size': 108.0},
    {'name': 'Rahul', 'initial': 'R', 'size': 74.0},
    {'name': 'Diya', 'initial': 'D', 'size': 82.0},
    {'name': 'Adith', 'initial': 'A', 'size': 100.0},
    {'name': 'Maya', 'initial': 'M', 'size': 68.0},
    {'name': 'Rohan', 'initial': 'R', 'size': 84.0},
  ];

  final List<Offset> positions = [
    const Offset(0.18, 0.25),
    const Offset(0.52, 0.24),
    const Offset(0.82, 0.35),
    const Offset(0.32, 0.58),
    const Offset(0.70, 0.62),
    const Offset(0.16, 0.83),
    const Offset(0.82, 0.82),
  ];

  final List<Color> bubbleColors = [
    const Color(0xFFDCE9DD),
    const Color(0xFFF2DFD5),
    const Color(0xFFE2E3F2),
    const Color(0xFFF3E9C9),
    const Color(0xFFD9E9ED),
    const Color(0xFFEEDFEA),
    const Color(0xFFE6E8D9),
  ];

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showPerson(String name) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 36,
                child: Text(
                  name[0],
                  style: const TextStyle(fontSize: 28),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              const Text('NIT Calicut student'),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 320,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Stack(
                clipBehavior: Clip.hardEdge,
                children: List.generate(people.length, (index) {
                  final person = people[index];
                  final size = person['size'] as double;
                  final position = positions[index];

                  final phase = index * 0.9;

                  final verticalMovement =
                      math.sin(
                        _controller.value * 2 * math.pi + phase,
                      ) *
                      9;

                  final horizontalMovement =
                      math.cos(
                        _controller.value * 2 * math.pi + phase,
                      ) *
                      3;

                  return Positioned(
                    left: position.dx * constraints.maxWidth - size / 2,
                    top: position.dy * constraints.maxHeight - size / 2,
                    child: Transform.translate(
                      offset: Offset(
                        horizontalMovement,
                        verticalMovement,
                      ),
                      child: GestureDetector(
                        onTap: () => _showPerson(person['name']),
                        child: Container(
                          width: size,
                          height: size,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: bubbleColors[index],
                            border: Border.all(
                              color: Colors.white,
                              width: 4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: 0.07,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              person['initial'],
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF30332D),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          );
        },
      ),
    );
  }
}
