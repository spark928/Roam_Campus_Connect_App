import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:roam_campus_connect/features/chats/screens/chat_screen.dart';
import 'package:roam_campus_connect/features/navigation/widgets/navigation_bar.dart';
import 'package:roam_campus_connect/features/home/screens/home_screen.dart';
import 'package:roam_campus_connect/features/discovery/screens/discovery_screen.dart';
import 'package:roam_campus_connect/features/profile/screens/profile_screen.dart';
import 'package:roam_campus_connect/features/campus_map/services/nearby_people_service.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int selectedIndex = 0;
  bool hasActiveJourney = false;

  @override
  void initState() {
    super.initState();

    // Start location tracking when ROAM opens.
    unawaited(
      NearbyPeopleService.startForegroundTracking(),
    );
  }

  @override
  void dispose() {
    // Stop tracking when this navigation screen is destroyed.
    unawaited(
      NearbyPeopleService.stopForegroundTracking(),
    );

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showNavigation = !(selectedIndex == 0 && hasActiveJourney);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F4),
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: selectedIndex,
              children: [
                HomeScreen(
                  onJourneyChanged: (active) {
                    setState(() {
                      hasActiveJourney = active;
                    });
                  },
                ),
                const DiscoveryScreen(),
                const ChatsScreen(),
                const ProfileScreen(),
              ],
            ),
          ),

          if (showNavigation)
            Positioned(
              left: 0,
              right: 0,
              bottom: 25,
              child: Center(
                child: SizedBox(
                  width: 310,
                  child: RoamNavigationBar(
                    selectedIndex: selectedIndex,
                    onDestinationSelected: (index) {
                      setState(() {
                        selectedIndex = index;
                      });
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
