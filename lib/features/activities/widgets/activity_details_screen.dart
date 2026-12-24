import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:roam_campus_connect/features/activities/models/activity.dart';

class ActivityDetailsSheet extends StatefulWidget {
  final Activity activity;

  const ActivityDetailsSheet({
    super.key,
    required this.activity,
  });

  @override
  State<ActivityDetailsSheet> createState() => _ActivityDetailsSheetState();
}

class _ActivityDetailsSheetState extends State<ActivityDetailsSheet> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  Activity get activity => widget.activity;

  bool get isEvent => activity.type == 'event';

  Color get activityColor =>
      isEvent ? const Color(0xFFD97735) : const Color(0xFF287A52);

  @override
  void initState() {
    super.initState();

    // Refresh the countdown once every second.
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (mounted) {
          setState(() {
            _now = DateTime.now();
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  String _formatTime(DateTime date) {
    return TimeOfDay.fromDateTime(date.toLocal()).format(context);
  }

  String _formatCountdown(Duration duration) {
    if (duration.isNegative) return '0s';

    final days = duration.inDays;
    final hours = duration.inHours.remainder(24);
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (days > 0) {
      return '${days}d ${hours}h ${minutes}m';
    }

    if (duration.inHours > 0) {
      return '${duration.inHours}h ${minutes}m ${seconds}s';
    }

    if (duration.inMinutes > 0) {
      return '${minutes}m ${seconds}s';
    }

    return '${seconds}s';
  }

  Widget _buildCountdown() {
    final startsAt = activity.startsAt;
    final endsAt = activity.endsAt;

    late String heading;
    late String countdown;
    late IconData countdownIcon;
    late Color countdownColor;

    if (_now.isBefore(startsAt)) {
      heading = 'STARTS IN';
      countdown = _formatCountdown(startsAt.difference(_now));
      countdownIcon = Icons.hourglass_top_rounded;
      countdownColor = const Color(0xFF287A52);
    } else if (_now.isBefore(endsAt)) {
      heading = 'ENDS IN';
      countdown = _formatCountdown(endsAt.difference(_now));
      countdownIcon = Icons.timer_outlined;
      countdownColor = const Color(0xFFD97735);
    } else {
      heading = 'ACTIVITY ENDED';
      countdown = 'This activity has finished';
      countdownIcon = Icons.check_circle_outline;
      countdownColor = Colors.grey;
    }

    final isLive = !_now.isBefore(startsAt) && _now.isBefore(endsAt);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: countdownColor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: countdownColor.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: countdownColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              countdownIcon,
              color: countdownColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      heading,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                        color: countdownColor,
                      ),
                    ),
                    if (isLive) ...[
                      const SizedBox(width: 7),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFF287A52),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'LIVE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF287A52),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  countdown,
                  style: TextStyle(
                    fontSize: _now.isBefore(endsAt) ? 22 : 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF29372D),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSection() {
    final images = activity.imageUrls;

    if (images.isEmpty) {
      return Container(
        height: 175,
        width: double.infinity,
        decoration: BoxDecoration(
          color: activityColor.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isEvent ? Icons.event : Icons.groups,
              size: 48,
              color: activityColor,
            ),
            const SizedBox(height: 9),
            Text(
              isEvent ? 'No event photos' : 'Campus hangout',
              style: TextStyle(
                color: activityColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 215,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: PageView.builder(
          itemCount: images.length,
          itemBuilder: (context, index) {
            return Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  images[index],
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;

                    return Container(
                      color: const Color(0xFFE8EAE3),
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(
                        color: Color(0xFF287A52),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: const Color(0xFFE8EAE3),
                      alignment: Alignment.center,
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image_outlined,
                            size: 40,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Could not load image',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (images.length > 1)
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${index + 1}/${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrganiser() {
    final name = activity.creatorName?.trim().isNotEmpty == true
        ? activity.creatorName!
        : activity.creatorUsername?.trim().isNotEmpty == true
        ? activity.creatorUsername!
        : 'ROAM Student';

    final username = activity.creatorUsername;
    final avatarUrl = activity.creatorAvatarUrl;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEFEB),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: activityColor.withValues(alpha: 0.15),
            child: avatarUrl != null && avatarUrl.trim().isNotEmpty
                ? ClipOval(
                    child: Image.network(
                      avatarUrl,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.person,
                          color: activityColor,
                          size: 25,
                        );
                      },
                    ),
                  )
                : Icon(
                    Icons.person,
                    color: activityColor,
                    size: 25,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ORGANISED BY',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: Color(0xFF858780),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF29372D),
                  ),
                ),
                if (username != null && username.trim().isNotEmpty)
                  Text(
                    '@$username',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF858780),
                    ),
                  ),
              ],
            ),
          ),
          Icon(
            Icons.verified_user_outlined,
            color: activityColor,
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildTimeRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: activityColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              color: activityColor,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF777D74),
              ),
            ),
          ),
          Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF29372D),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final startsAt = activity.startsAt.toLocal();
    final endsAt = activity.endsAt.toLocal();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF9F9F5),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Sheet header
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 14, 8),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4D5CE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),

          // Scrollable details
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Type and status
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: activityColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isEvent ? 'EVENT' : 'HANGOUT',
                          style: TextStyle(
                            color: activityColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (_now.isBefore(activity.startsAt))
                        const Text(
                          'UPCOMING',
                          style: TextStyle(
                            color: Color(0xFF287A52),
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        )
                      else if (_now.isBefore(activity.endsAt))
                        const Text(
                          'HAPPENING NOW',
                          style: TextStyle(
                            color: Color(0xFFD97735),
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        )
                      else
                        const Text(
                          'ENDED',
                          style: TextStyle(
                            color: Colors.grey,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Title
                  Text(
                    activity.title,
                    style: const TextStyle(
                      fontSize: 25,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF29372D),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Images
                  _buildImageSection(),

                  const SizedBox(height: 20),

                  // Live countdown
                  _buildCountdown(),

                  const SizedBox(height: 22),

                  // Organiser
                  _buildOrganiser(),

                  const SizedBox(height: 22),

                  // Description
                  if (activity.description != null &&
                      activity.description!.trim().isNotEmpty) ...[
                    const Text(
                      'ABOUT',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: Color(0xFF858780),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      activity.description!,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: Color(0xFF555B52),
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],

                  // Schedule
                  const Text(
                    'SCHEDULE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: Color(0xFF858780),
                    ),
                  ),
                  const SizedBox(height: 8),

                  _buildTimeRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date',
                    value: _formatDate(startsAt),
                  ),

                  _buildTimeRow(
                    icon: Icons.play_circle_outline,
                    label: 'Starts at',
                    value: _formatTime(startsAt),
                  ),

                  _buildTimeRow(
                    icon: Icons.stop_circle_outlined,
                    label: 'Ends at',
                    value: _formatTime(endsAt),
                  ),

                  const SizedBox(height: 18),

                  // Location
                  const Text(
                    'LOCATION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: Color(0xFF858780),
                    ),
                  ),
                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDEFEB),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Color(0xFF287A52),
                          size: 23,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activity.locationName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF29372D),
                                ),
                              ),
                              if (activity.latitude != null &&
                                  activity.longitude != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '${activity.latitude!.toStringAsFixed(5)}, '
                                  '${activity.longitude!.toStringAsFixed(5)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF858780),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Maximum participants
                  if (activity.maxParticipants != null) ...[
                    const SizedBox(height: 18),
                    _buildTimeRow(
                      icon: Icons.people_outline,
                      label: 'Maximum participants',
                      value: '${activity.maxParticipants}',
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Close button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF287A52),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
