import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:roam_campus_connect/features/campus_map/services/nearby_people_service.dart';
import 'package:roam_campus_connect/features/campus_map/screens/student_profile_screen.dart';

class PeopleBubbleField extends StatefulWidget {
  const PeopleBubbleField({super.key});

  @override
  State<PeopleBubbleField> createState() => _PeopleBubbleFieldState();
}

class _PeopleBubbleFieldState extends State<PeopleBubbleField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Future<List<Map<String, dynamic>>> _peopleFuture;

  final List<Offset> positions = [
    const Offset(0.16, 0.25),
    const Offset(0.48, 0.22),
    const Offset(0.82, 0.34),
    const Offset(0.30, 0.59),
    const Offset(0.70, 0.62),
    const Offset(0.13, 0.84),
    const Offset(0.88, 0.82),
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

  final List<double> bubbleSizes = [
    78,
    94,
    70,
    84,
    90,
    68,
    76,
  ];

  @override
  void initState() {
    super.initState();

    _peopleFuture = NearbyPeopleService.getNearbyPeople();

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

  void _refreshPeople() {
    setState(() {
      _peopleFuture = NearbyPeopleService.getNearbyPeople();
    });
  }

  // Open the full student profile.
  void _openPerson(Map<String, dynamic> person) {
    final userId = person['user_id']?.toString();

    if (userId == null || userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not identify this student.'),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudentProfileScreen(
          person: person,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _peopleFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 320,
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return SizedBox(
            height: 320,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_off_outlined,
                    size: 34,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Could not load nearby students.',
                    style: TextStyle(color: Colors.black54),
                  ),
                  TextButton(
                    onPressed: _refreshPeople,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        }

        final people = snapshot.data ?? [];

        if (people.isEmpty) {
          return SizedBox(
            height: 320,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.people_outline,
                    size: 42,
                    color: Color(0xFF8A9B8D),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'No students nearby right now.',
                    style: TextStyle(
                      color: Color(0xFF536357),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  TextButton(
                    onPressed: _refreshPeople,
                    child: const Text('Refresh'),
                  ),
                ],
              ),
            ),
          );
        }

        final visiblePeople = people.take(7).toList();

        return SizedBox(
          height: 320,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Stack(
                    clipBehavior: Clip.none,
                    children: List.generate(
                      visiblePeople.length,
                      (index) {
                        final person = visiblePeople[index];

                        final name =
                            person['full_name']?.toString() ?? 'Student';

                        final avatar = person['avatar_url']?.toString() ?? '';

                        final size = bubbleSizes[index];
                        final position = positions[index];

                        final phase = index * 0.9;

                        final double left =
                            (position.dx * constraints.maxWidth - size / 2)
                                .clamp(
                                  0.0,
                                  math.max(
                                    0.0,
                                    constraints.maxWidth - size,
                                  ),
                                )
                                .toDouble();

                        final double top =
                            (position.dy * constraints.maxHeight - size / 2)
                                .clamp(
                                  0.0,
                                  math.max(
                                    0.0,
                                    constraints.maxHeight - size,
                                  ),
                                )
                                .toDouble();

                        final verticalMovement =
                            math.sin(
                              _controller.value * 2 * math.pi + phase,
                            ) *
                            8;

                        final horizontalMovement =
                            math.cos(
                              _controller.value * 2 * math.pi + phase,
                            ) *
                            3;

                        return Positioned(
                          left: left,
                          top: top,
                          child: Transform.translate(
                            offset: Offset(
                              horizontalMovement,
                              verticalMovement,
                            ),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _openPerson(person),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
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
                                            alpha: 0.10,
                                          ),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: ClipOval(
                                      child: avatar.isNotEmpty
                                          ? Image.network(
                                              avatar,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) {
                                                return _buildInitial(name);
                                              },
                                            )
                                          : _buildInitial(name),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.92,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      name.split(' ').first,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF30332D),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildInitial(String name) {
    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
