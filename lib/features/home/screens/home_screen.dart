import 'package:material_ui/material_ui.dart';
import 'package:roam_campus_connect/features/campus_map/screens/map_3d_test_screen.dart';
import 'package:roam_campus_connect/features/campus_map/services/nearby_people_service.dart';
import 'package:roam_campus_connect/features/campus_map/widgets/people_bubble_field.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<bool>? onJourneyChanged;

  const HomeScreen({
    super.key,
    this.onJourneyChanged,
  });

  void _showNearbyPeople(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.65,
          decoration: const BoxDecoration(
            color: Color(0xFFF7F7F4),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),

              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              const Padding(
                padding: EdgeInsets.fromLTRB(22, 20, 22, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'People nearby',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2A1B47),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Students within 1 km of you',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const Divider(),

              const Expanded(
                child: SingleChildScrollView(
                  child: PeopleBubbleField(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Map3DTestScreen(
              onJourneyChanged: onJourneyChanged,
            ),
          ),

          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'ROAM',
                  style: TextStyle(
                    color: Color.fromARGB(255, 42, 27, 71),
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          // Nearby People button
          Positioned(
            left: 20,
            right: 20,
            bottom: 110,
            child: Center(
              child: ElevatedButton.icon(
                onPressed: () => _showNearbyPeople(context),
                icon: const Icon(Icons.people_alt_outlined),
                label: const Text('People nearby'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2A1B47),
                  foregroundColor: Colors.white,
                  elevation: 5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
