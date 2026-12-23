import 'package:material_ui/material_ui.dart';
import 'package:roam_campus_connect/features/campus_map/screens/map_3d_test_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<bool>? onJourneyChanged;

  const HomeScreen({
    super.key,
    this.onJourneyChanged,
  });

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
                IconButton(
                  icon: const Icon(
                    Icons.notifications_none,
                    color: Color.fromARGB(255, 42, 27, 71),
                    size: 28,
                  ),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
