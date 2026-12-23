import 'package:material_ui/material_ui.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const Color background = Color(0xFFF7F7F4);
  static const Color textDark = Color(0xFF20221F);
  static const Color textMuted = Color(0xFF858780);
  static const Color sage = Color(0xFFDCE9DD);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'My Profile',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                      color: textDark,
                    ),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.settings_outlined),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: textDark,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // Profile identity
              Center(
                child: Column(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: sage,
                            border: Border.all(
                              color: Colors.white,
                              width: 5,
                            ),
                          ),
                          child: const Icon(
                            Icons.person,
                            size: 65,
                            color: Color(0xFF647A66),
                          ),
                        ),
                        Positioned(
                          bottom: 3,
                          right: 3,
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: const BoxDecoration(
                              color: textDark,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.edit,
                              color: Colors.white,
                              size: 15,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    const Text(
                      'Steve Paul Joju',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: textDark,
                      ),
                    ),

                    const SizedBox(height: 4),

                    const Text(
                      '@stevepaul · NIT Calicut',
                      style: TextStyle(
                        fontSize: 13,
                        color: textMuted,
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Exploring campus, one day at a time 🌿',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: textDark,
                      ),
                    ),

                    const SizedBox(height: 18),

                    OutlinedButton(
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textDark,
                        side: const BorderSide(color: Color(0xFFDADCD5)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 12,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Edit Profile'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // Activity statistics
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _StatItem(number: '12', label: 'Friends'),
                    _StatItem(number: '08', label: 'Posts'),
                    _StatItem(number: '05', label: 'Events'),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // About section
              const Text(
                'A little about me',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textDark,
                ),
              ),

              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Column(
                  children: [
                    _InfoRow(
                      icon: Icons.school_outlined,
                      title: 'Course',
                      value: 'B.Tech · Computer Science',
                    ),
                    SizedBox(height: 18),
                    _InfoRow(
                      icon: Icons.calendar_today_outlined,
                      title: 'Year',
                      value: '2nd Year',
                    ),
                    SizedBox(height: 18),
                    _InfoRow(
                      icon: Icons.location_on_outlined,
                      title: 'Campus',
                      value: 'NIT Calicut',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // Interests
              const Text(
                'Interests',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textDark,
                ),
              ),

              const SizedBox(height: 14),

              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  _InterestChip(label: '⚽ Football'),
                  _InterestChip(label: '💻 Technology'),
                  _InterestChip(label: '🎮 Gaming'),
                  _InterestChip(label: '🎵 Music'),
                ],
              ),

              const SizedBox(height: 32),

              // Profile menu
              const Text(
                'Your space',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textDark,
                ),
              ),

              const SizedBox(height: 12),

              _MenuTile(
                icon: Icons.grid_view_rounded,
                title: 'My Posts',
                subtitle: 'Your campus moments',
                onTap: () {},
              ),
              _MenuTile(
                icon: Icons.bookmark_outline_rounded,
                title: 'Saved Places',
                subtitle: 'Places you want to explore',
                onTap: () {},
              ),
              _MenuTile(
                icon: Icons.people_outline_rounded,
                title: 'My Friends',
                subtitle: 'People in your circle',
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String number;
  final String label;

  const _StatItem({
    required this.number,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          number,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: ProfileScreen.textDark,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: ProfileScreen.textMuted,
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: ProfileScreen.textMuted, size: 21),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: ProfileScreen.textMuted,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ProfileScreen.textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InterestChip extends StatelessWidget {
  final String label;

  const _InterestChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EFE8),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          color: ProfileScreen.textDark,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 5),
      leading: Container(
        width: 43,
        height: 43,
        decoration: BoxDecoration(
          color: const Color(0xFFE9EFE8),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: ProfileScreen.textDark),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: ProfileScreen.textMuted,
          fontSize: 12,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: ProfileScreen.textMuted,
      ),
      onTap: onTap,
    );
  }
}
