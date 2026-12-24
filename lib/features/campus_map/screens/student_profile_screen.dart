import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StudentProfileScreen extends StatefulWidget {
  final Map<String, dynamic> person;

  const StudentProfileScreen({
    super.key,
    required this.person,
  });

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _loading = true;
  bool _busy = false;

  String _relationship = 'none';
  String? _requestId;
  String? _error;

  String _departmentName = 'Department not specified';
  String _departmentCode = '';

  Map<String, dynamic> _profile = {};

  String get _otherUserId => widget.person['user_id']?.toString() ?? '';

  String? get _currentUserId => _supabase.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _loadPageData();
  }

  // --------------------------------------------------
  // LOAD PROFILE
  // --------------------------------------------------

  Future<void> _loadPageData() async {
    if (_otherUserId.isEmpty) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Student profile could not be identified.';
      });
      return;
    }

    try {
      final profileResult = await _supabase
          .from('profiles')
          .select(
            'id,full_name,username,avatar_url,bio,gender,'
            'batch_year,department_id,interests',
          )
          .eq('id', _otherUserId)
          .maybeSingle();

      if (profileResult == null) {
        throw Exception('Could not find this student profile.');
      }

      final profile = Map<String, dynamic>.from(profileResult);

      _profile = {
        ...widget.person,
        ...profile,
      };

      // Fetch department details.
      final departmentId = profile['department_id']?.toString();

      if (departmentId != null && departmentId.isNotEmpty) {
        try {
          final departmentResult = await _supabase
              .from('departments')
              .select('name,code')
              .eq('id', departmentId)
              .maybeSingle();

          if (departmentResult != null) {
            _departmentName =
                departmentResult['name']?.toString() ??
                'Department not specified';

            _departmentCode = departmentResult['code']?.toString() ?? '';
          }
        } catch (e) {
          debugPrint('DEPARTMENT FETCH ERROR: $e');
        }
      }

      // Relationship failures must not prevent the profile from loading.
      await _loadRelationship();

      if (!mounted) return;

      setState(() {
        _loading = false;
      });
    } catch (e) {
      debugPrint('PROFILE LOAD ERROR: $e');

      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  // --------------------------------------------------
  // CHECK FRIENDSHIP STATUS
  // --------------------------------------------------

  Future<void> _loadRelationship() async {
    final currentUserId = _currentUserId;

    if (currentUserId == null) {
      _relationship = 'signed_out';
      return;
    }

    if (currentUserId == _otherUserId) {
      _relationship = 'self';
      return;
    }

    try {
      // First check accepted friendships.
      final friendships = await _supabase
          .from('friendships')
          .select('user1_id,user2_id')
          .or(
            'and(user1_id.eq.$currentUserId,user2_id.eq.$_otherUserId),'
            'and(user1_id.eq.$_otherUserId,user2_id.eq.$currentUserId)',
          )
          .limit(1);

      if (friendships.isNotEmpty) {
        _relationship = 'friends';
        _requestId = null;
        return;
      }

      // Then check pending or previous requests.
      final requests = await _supabase
          .from('friend_requests')
          .select('id,sender_id,receiver_id,status,created_at')
          .or(
            'and(sender_id.eq.$currentUserId,receiver_id.eq.$_otherUserId),'
            'and(sender_id.eq.$_otherUserId,receiver_id.eq.$currentUserId)',
          )
          .order('created_at', ascending: false)
          .limit(1);

      if (requests.isEmpty) {
        _relationship = 'none';
        _requestId = null;
        return;
      }

      final request = Map<String, dynamic>.from(requests.first);

      final status = request['status']?.toString();
      final senderId = request['sender_id']?.toString();

      _requestId = request['id']?.toString();

      if (status == 'accepted') {
        _relationship = 'friends';
      } else if (status == 'pending') {
        _relationship = senderId == currentUserId ? 'sent' : 'incoming';
      } else {
        _relationship = 'none';
        _requestId = null;
      }
    } catch (e) {
      debugPrint('RELATIONSHIP CHECK ERROR: $e');

      // Allow the profile to load even if relationship
      // queries fail. The actual insert/update will report
      // any permission problem to the user.
      _relationship = 'none';
      _requestId = null;
    }
  }

  // --------------------------------------------------
  // SEND FRIEND REQUEST
  // --------------------------------------------------

  Future<void> _sendFriendRequest() async {
    final currentUserId = _currentUserId;

    if (currentUserId == null) {
      _showMessage('Please sign in first.');
      return;
    }

    if (_otherUserId.isEmpty || currentUserId == _otherUserId) {
      return;
    }

    setState(() {
      _busy = true;
    });

    try {
      // Check again to avoid sending duplicate pending requests.
      await _loadRelationship();

      if (!mounted) return;

      if (_relationship == 'friends') {
        setState(() {
          _busy = false;
        });
        _showMessage('You are already friends.');
        return;
      }

      if (_relationship == 'sent') {
        setState(() {
          _busy = false;
        });
        _showMessage('A friend request has already been sent.');
        return;
      }

      if (_relationship == 'incoming') {
        setState(() {
          _busy = false;
        });
        _showMessage('This student has already sent you a request.');
        return;
      }

      await _supabase.from('friend_requests').insert({
        'sender_id': currentUserId,
        'receiver_id': _otherUserId,
        'status': 'pending',
      });

      if (!mounted) return;

      // Update the button immediately.
      setState(() {
        _relationship = 'sent';
        _requestId = null;
        _busy = false;
      });

      _showMessage('Friend request sent!');
    } catch (e) {
      debugPrint('SEND FRIEND REQUEST ERROR: $e');

      if (!mounted) return;

      setState(() {
        _busy = false;
      });

      _showMessage('Could not send friend request: $e');
    }
  }

  // --------------------------------------------------
  // ENSURE FRIENDSHIP RECORD EXISTS
  // --------------------------------------------------

  Future<void> _ensureFriendshipRecord() async {
    final currentUserId = _currentUserId;

    if (currentUserId == null) {
      throw Exception('You are not signed in.');
    }

    final existing = await _supabase
        .from('friendships')
        .select('user1_id,user2_id')
        .or(
          'and(user1_id.eq.$currentUserId,user2_id.eq.$_otherUserId),'
          'and(user1_id.eq.$_otherUserId,user2_id.eq.$currentUserId)',
        )
        .limit(1);

    if (existing.isNotEmpty) return;

    // Keep the pair in a consistent order.
    final ids = [currentUserId, _otherUserId]..sort();

    await _supabase.from('friendships').insert({
      'user1_id': ids[0],
      'user2_id': ids[1],
    });
  }

  // --------------------------------------------------
  // ACCEPT FRIEND REQUEST
  // --------------------------------------------------

  Future<void> _acceptFriendRequest() async {
    final currentUserId = _currentUserId;
    final requestId = _requestId;

    if (currentUserId == null || requestId == null) return;

    setState(() {
      _busy = true;
    });

    try {
      // Step 1: Accept the request in Supabase.
      final result = await _supabase
          .from('friend_requests')
          .update({
            'status': 'accepted',
          })
          .eq('id', requestId)
          .eq('receiver_id', currentUserId)
          .eq('status', 'pending')
          .select('id,status')
          .maybeSingle();

      if (result == null || result['status'] != 'accepted') {
        throw Exception('Friend request was not accepted.');
      }

      // Step 2: Immediately update the profile UI.
      if (!mounted) return;

      setState(() {
        _relationship = 'friends';
        _requestId = null;
        _busy = false;
      });

      _showMessage('Friend request accepted! You are now friends.');

      // Step 3: Ensure the friendship record exists for Chats.
      try {
        await _ensureFriendshipRecord();

        debugPrint('FRIENDSHIP RECORD VERIFIED/CREATED');
      } catch (e) {
        debugPrint('FRIENDSHIP SYNC ERROR: $e');

        if (mounted) {
          _showMessage(
            'Request accepted, but your Chats friendship list '
            'could not be updated: $e',
          );
        }
      }
    } catch (e) {
      debugPrint('ACCEPT REQUEST ERROR: $e');

      if (!mounted) return;

      setState(() {
        _busy = false;
      });

      _showMessage('Could not accept request: $e');
    }
  }

  // --------------------------------------------------
  // REJECT FRIEND REQUEST
  // --------------------------------------------------

  Future<void> _rejectFriendRequest() async {
    final currentUserId = _currentUserId;
    final requestId = _requestId;

    if (currentUserId == null || requestId == null) return;

    setState(() {
      _busy = true;
    });

    try {
      await _supabase
          .from('friend_requests')
          .update({
            'status': 'rejected',
          })
          .eq('id', requestId)
          .eq('receiver_id', currentUserId)
          .eq('status', 'pending');

      if (!mounted) return;

      setState(() {
        _relationship = 'none';
        _requestId = null;
        _busy = false;
      });

      _showMessage('Friend request rejected.');
    } catch (e) {
      debugPrint('REJECT REQUEST ERROR: $e');

      if (!mounted) return;

      setState(() {
        _busy = false;
      });

      _showMessage('Could not reject request: $e');
    }
  }

  // --------------------------------------------------
  // MESSAGE
  // --------------------------------------------------

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // --------------------------------------------------
  // PROFILE HELPERS
  // --------------------------------------------------

  String _value(String key, [String fallback = '']) {
    final value = _profile[key]?.toString().trim();

    if (value == null || value.isEmpty || value == 'null') {
      return fallback;
    }

    return value;
  }

  String _distanceLabel() {
    final value = widget.person['distance_meters'];

    final distance = value is num
        ? value.round()
        : int.tryParse(value?.toString() ?? '') ?? 0;

    if (distance < 1000) {
      return 'Approximately ${distance}m away';
    }

    return 'Approximately '
        '${(distance / 1000).toStringAsFixed(1)} km away';
  }

  List<String> _interests() {
    final raw = _profile['interests'];

    if (raw is! List) return [];

    return raw
        .map((item) => item.toString())
        .where((item) => item.trim().isNotEmpty)
        .toList();
  }

  // --------------------------------------------------
  // FRIENDSHIP BUTTON
  // --------------------------------------------------

  Widget _buildRelationshipActions() {
    if (_busy) {
      return const Padding(
        padding: EdgeInsets.all(10),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    switch (_relationship) {
      case 'friends':
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF2E9),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.people_alt,
                color: Color(0xFF287A52),
              ),
              SizedBox(width: 9),
              Text(
                'Friends',
                style: TextStyle(
                  color: Color(0xFF287A52),
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        );

      case 'sent':
        return SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(Icons.hourglass_top),
            label: const Text('Request Sent'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        );

      case 'incoming':
        return Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _acceptFriendRequest,
                icon: const Icon(Icons.check),
                label: const Text('Accept'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF287A52),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _rejectFriendRequest,
                icon: const Icon(Icons.close),
                label: const Text('Reject'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        );

      case 'self':
        return const SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: null,
            child: Text('This is you'),
          ),
        );

      case 'signed_out':
        return const Text(
          'Sign in to connect with students.',
          textAlign: TextAlign.center,
        );

      default:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _sendFriendRequest,
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text(
              'Add Friend',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF287A52),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        );
    }
  }

  // --------------------------------------------------
  // AVATAR
  // --------------------------------------------------

  Widget _buildAvatarFallback(String name) {
    return Container(
      color: const Color(0xFFDCE9DD),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(
          fontSize: 42,
          fontWeight: FontWeight.w700,
          color: Color(0xFF287A52),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // SECTION CARD
  // --------------------------------------------------

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 19,
                color: const Color(0xFF287A52),
              ),
              const SizedBox(width: 9),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF29372D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  // --------------------------------------------------
  // DETAIL ROW
  // --------------------------------------------------

  Widget _detailRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: Colors.black45,
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF29372D),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final name = _value('full_name', 'Student');
    final username = _value('username');
    final avatar = _value('avatar_url');
    final bio = _value('bio', 'No bio added yet.');
    final gender = _value('gender');
    final batch = _value('batch_year');

    final interests = _interests();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F1),
      appBar: AppBar(
        title: const Text(
          'Student Profile',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF29372D),
          ),
        ),
        backgroundColor: const Color(0xFFF5F6F1),
        foregroundColor: const Color(0xFF29372D),
        elevation: 0,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.person_off_outlined,
                      size: 42,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _loading = true;
                          _error = null;
                        });
                        _loadPageData();
                      },
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                // --------------------------------
                // PROFILE HEADER
                // --------------------------------

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                    22,
                    26,
                    22,
                    22,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.045,
                        ),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 112,
                        height: 112,
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFDCE9DD),
                        ),
                        child: ClipOval(
                          child: avatar.isNotEmpty
                              ? Image.network(
                                  avatar,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) {
                                    return _buildAvatarFallback(name);
                                  },
                                )
                              : _buildAvatarFallback(name),
                        ),
                      ),

                      const SizedBox(height: 16),

                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF29372D),
                        ),
                      ),

                      if (username.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          '@$username',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black54,
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF2E9),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.near_me_outlined,
                              size: 16,
                              color: Color(0xFF287A52),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _distanceLabel(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF287A52),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ADD FRIEND BUTTON IS PROMINENTLY
                      // DISPLAYED INSIDE THE PROFILE HEADER.
                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        child: _buildRelationshipActions(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // --------------------------------
                // ABOUT
                // --------------------------------
                _sectionCard(
                  title: 'About',
                  icon: Icons.person_outline,
                  child: Text(
                    bio,
                    style: const TextStyle(
                      height: 1.5,
                      fontSize: 14,
                      color: Color(0xFF536357),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // --------------------------------
                // STUDENT DETAILS
                // --------------------------------
                _sectionCard(
                  title: 'Student Details',
                  icon: Icons.school_outlined,
                  child: Column(
                    children: [
                      _detailRow(
                        Icons.account_balance_outlined,
                        'Department',
                        _departmentName,
                      ),
                      if (_departmentCode.isNotEmpty)
                        _detailRow(
                          Icons.short_text,
                          'Department code',
                          _departmentCode,
                        ),
                      if (batch.isNotEmpty)
                        _detailRow(
                          Icons.calendar_today_outlined,
                          'Batch',
                          batch,
                        ),
                      if (gender.isNotEmpty)
                        _detailRow(
                          Icons.person_outline,
                          'Gender',
                          gender,
                        ),
                    ],
                  ),
                ),

                // --------------------------------
                // INTERESTS
                // --------------------------------
                if (interests.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _sectionCard(
                    title: 'Interests',
                    icon: Icons.interests_outlined,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: interests.map((interest) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF2E9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            interest,
                            style: const TextStyle(
                              color: Color(0xFF287A52),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
