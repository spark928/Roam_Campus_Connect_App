import 'dart:async';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:roam_campus_connect/features/discovery/services/story_service.dart';
import 'package:roam_campus_connect/features/discovery/screens/instants_camera_screen.dart';

class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  final PageController _storyController = PageController();
  final TextEditingController _searchController = TextEditingController();

  final Map<int, int> _currentImage = {};

  final StoryService _storyService = StoryService();
  final SupabaseClient _client = Supabase.instance.client;

  Timer? _searchDebounce;

  StateSetter? _friendIslandSetState;

  // STORIES
  List<Map<String, dynamic>> _stories = [];

  bool _isLoadingStories = true;
  bool _isPublishingStory = false;
  String? _storyLoadError;

  // STUDENT SEARCH
  String _searchQuery = '';
  List<Map<String, dynamic>> _searchResults = [];

  bool _isSearching = false;
  String? _searchError;

  int _searchVersion = 0;

  // FRIEND REQUESTS
  List<Map<String, dynamic>> _friendRequests = [];
  List<Map<String, dynamic>> _friendships = [];

  final Set<String> _busyStudentIds = {};

  @override
  void initState() {
    super.initState();
    _loadStories();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _storyController.dispose();
    super.dispose();
  }

  // ============================================================
  // STORIES
  // ============================================================

  Future<void> _loadStories() async {
    if (mounted) {
      setState(() {
        _isLoadingStories = true;
        _storyLoadError = null;
      });
    }

    try {
      final stories = await _storyService.fetchActiveStories();

      if (!mounted) return;

      setState(() {
        _stories = stories;
        _currentImage.clear();
        _storyLoadError = null;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _storyController.hasClients) {
          _storyController.jumpToPage(0);
        }
      });
    } catch (error) {
      debugPrint('Loading stories failed: $error');

      if (!mounted) return;

      setState(() {
        _storyLoadError = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingStories = false;
        });
      }
    }
  }

  // OPEN CUSTOM CAMERA
  Future<void> _openCamera() async {
    if (_isPublishingStory) return;

    final photos = await Navigator.push<List<XFile>>(
      context,
      MaterialPageRoute(
        builder: (_) => const InstantsCameraScreen(),
      ),
    );

    if (!mounted || photos == null || photos.isEmpty) return;

    setState(() {
      _isPublishingStory = true;
    });

    try {
      await _storyService.publishPhotos(photos);

      await _loadStories();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your story is live!'),
        ),
      );
    } catch (error) {
      debugPrint('Story publishing failed: $error');

      if (!mounted) return;

      final message = error.toString().contains('DAILY_STORY_LIMIT')
          ? "You've reached today's 4-photo story limit."
          : 'Could not publish your story. Please try again.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPublishingStory = false;
        });
      }
    }
  }

  // NEXT STORY IMAGE
  void _nextImage(int studentIndex) {
    if (studentIndex >= _stories.length) return;

    final images = _stories[studentIndex]['images'] as List<dynamic>;
    final current = _currentImage[studentIndex] ?? 0;

    if (current < images.length - 1) {
      setState(() {
        _currentImage[studentIndex] = current + 1;
      });
    } else if (studentIndex < _stories.length - 1) {
      _storyController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  // PREVIOUS STORY IMAGE
  void _previousImage(int studentIndex) {
    if (studentIndex < 0 || studentIndex >= _stories.length) return;

    final current = _currentImage[studentIndex] ?? 0;

    if (current > 0) {
      setState(() {
        _currentImage[studentIndex] = current - 1;
      });
    } else if (studentIndex > 0) {
      final previousImages =
          _stories[studentIndex - 1]['images'] as List<dynamic>;

      setState(() {
        _currentImage[studentIndex - 1] = previousImages.length - 1;
      });

      _storyController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  // ============================================================
  // FIND FRIENDS ISLAND
  // ============================================================

  Future<void> _openFriendSearch() async {
    _searchDebounce?.cancel();
    _searchVersion++;

    _searchController.clear();

    setState(() {
      _searchQuery = '';
      _searchResults = [];
      _searchError = null;
      _isSearching = false;
    });

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Find Friends',
      barrierColor: Colors.black.withValues(alpha: 0.65),
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return SafeArea(
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              _friendIslandSetState = setDialogState;

              return _buildFriendSearchIsland(
                context,
                setDialogState,
              );
            },
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );

        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: 0.94,
              end: 1,
            ).animate(curvedAnimation),
            child: child,
          ),
        );
      },
    );

    // Clean up the search when the island closes.
    _friendIslandSetState = null;
    _searchDebounce?.cancel();
    _searchVersion++;

    if (!mounted) return;

    setState(() {
      _searchQuery = '';
      _searchResults = [];
      _searchError = null;
      _isSearching = false;
    });

    _searchController.clear();
  }

  // Refresh the island whenever asynchronous search or request data changes.
  void _refreshFriendIsland() {
    if (!mounted) return;

    final update = _friendIslandSetState;

    if (update != null) {
      update(() {});
    }
  }

  // ============================================================
  // FRIEND SEARCH ISLAND UI
  // ============================================================

  Widget _buildFriendSearchIsland(
    BuildContext context,
    StateSetter setDialogState,
  ) {
    final screenSize = MediaQuery.of(context).size;

    final panelWidth = screenSize.width > 512 ? 480.0 : screenSize.width - 32;

    final panelHeight = screenSize.height * 0.76;

    return Center(
      child: Material(
        color: Colors.transparent,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: 28,
              sigmaY: 28,
            ),
            child: Container(
              width: panelWidth,
              height: panelHeight,
              decoration: BoxDecoration(
                color: const Color(0xE9151719),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.19),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 35,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(19),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ISLAND HEADER
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.09),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                          child: const Icon(
                            Icons.person_add_alt_1_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),

                        const SizedBox(width: 12),

                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Find Friends',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Find people from your campus',
                                style: TextStyle(
                                  color: Color(0xFF999FA4),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // CLOSE BUTTON
                        _buildIslandCloseButton(
                          () => Navigator.pop(context),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // SEARCH FIELD
                    _buildIslandSearchField(setDialogState),

                    const SizedBox(height: 20),

                    // SECTION LABEL
                    Text(
                      _searchQuery.isEmpty
                          ? 'SEARCH FOR STUDENTS'
                          : 'SEARCH RESULTS',
                      style: const TextStyle(
                        color: Color(0xFF8F969C),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                      ),
                    ),

                    const SizedBox(height: 13),

                    // SEARCH RESULTS
                    Expanded(
                      child: _buildFriendSearchContent(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // CLOSE BUTTON
  Widget _buildIslandCloseButton(VoidCallback onTap) {
    return ClipOval(
      child: Material(
        color: Colors.white.withValues(alpha: 0.07),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.13),
              ),
            ),
            child: const Icon(
              Icons.close_rounded,
              color: Color(0xFFBFC3C7),
              size: 19,
            ),
          ),
        ),
      ),
    );
  }

  // ISLAND SEARCH FIELD
  Widget _buildIslandSearchField(StateSetter setDialogState) {
    return Container(
      height: 51,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.075),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 15),

          const Icon(
            Icons.search_rounded,
            size: 21,
            color: Color(0xFF999FA4),
          ),

          const SizedBox(width: 11),

          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
              ),
              cursorColor: Colors.white,
              textCapitalization: TextCapitalization.none,
              autocorrect: false,
              decoration: const InputDecoration(
                hintText: 'Name or username',
                hintStyle: TextStyle(
                  color: Color(0xFF777D82),
                  fontSize: 13,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),

          if (_searchQuery.isNotEmpty)
            IconButton(
              tooltip: 'Clear search',
              onPressed: () {
                _searchController.clear();
                _onSearchChanged('');
                FocusScope.of(context).unfocus();
              },
              icon: const Icon(
                Icons.close_rounded,
                size: 18,
                color: Color(0xFF9DA2A6),
              ),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }

  // FRIEND SEARCH CONTENT
  Widget _buildFriendSearchContent() {
    if (_searchQuery.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.055),
              ),
              child: const Icon(
                Icons.people_outline_rounded,
                color: Color(0xFF92999E),
                size: 31,
              ),
            ),

            const SizedBox(height: 15),

            const Text(
              'Who are you looking for?',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 7),

            const Text(
              'Search by a student\'s name or username.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF858A8F),
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    }

    if (_isSearching) {
      return const Center(
        child: CircularProgressIndicator(
          color: Colors.white,
          strokeWidth: 2,
        ),
      );
    }

    if (_searchError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: Color(0xFF858A8F),
              size: 35,
            ),
            const SizedBox(height: 12),
            Text(
              _searchError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFB0B4B8),
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_search_rounded,
              size: 39,
              color: Color(0xFF74797E),
            ),
            SizedBox(height: 12),
            Text(
              'No students found',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Try another name or username.',
              style: TextStyle(
                color: Color(0xFF858A8F),
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 10),
      itemCount: _searchResults.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        return _buildStudentResult(_searchResults[index]);
      },
    );
  }

  // ============================================================
  // STUDENT SEARCH
  // ============================================================

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();

    final query = value.trim();
    final version = ++_searchVersion;

    setState(() {
      _searchQuery = query;
      _searchResults = [];
      _searchError = null;
      _isSearching = query.isNotEmpty;
    });

    _refreshFriendIsland();

    if (query.isEmpty) return;

    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
      () {
        _searchStudents(query, version);
      },
    );
  }

  Future<void> _searchStudents(String query, int version) async {
    final currentUser = _client.auth.currentUser;

    if (currentUser == null) {
      if (!mounted || version != _searchVersion) return;

      setState(() {
        _isSearching = false;
        _searchError = 'Please sign in to search for students.';
      });

      _refreshFriendIsland();
      return;
    }

    try {
      const fields = 'id, full_name, username, avatar_url, bio';

      // Search by full name.
      final nameRows = await _client
          .from('profiles')
          .select(fields)
          .ilike('full_name', '%$query%')
          .neq('id', currentUser.id)
          .limit(15);

      // Search by username.
      final usernameRows = await _client
          .from('profiles')
          .select(fields)
          .ilike('username', '%$query%')
          .neq('id', currentUser.id)
          .limit(15);

      if (!mounted || version != _searchVersion) return;

      // Combine results and remove duplicates.
      final Map<String, Map<String, dynamic>> uniqueStudents = {};

      for (final row in [...nameRows, ...usernameRows]) {
        final student = Map<String, dynamic>.from(row);
        final id = student['id']?.toString();

        if (id != null) {
          uniqueStudents[id] = student;
        }
      }

      final results = uniqueStudents.values.toList();

      results.sort((a, b) {
        final nameA = (a['full_name'] ?? '').toString().toLowerCase();
        final nameB = (b['full_name'] ?? '').toString().toLowerCase();

        return nameA.compareTo(nameB);
      });

      await _refreshRelationshipData();

      if (!mounted || version != _searchVersion) return;

      setState(() {
        _searchResults = results;
        _isSearching = false;
        _searchError = null;
      });

      _refreshFriendIsland();
    } catch (error) {
      debugPrint('Student search failed: $error');

      if (!mounted || version != _searchVersion) return;

      setState(() {
        _isSearching = false;
        _searchError =
            'Could not search students. Check your connection and database setup.';
      });

      _refreshFriendIsland();
    }
  }

  // ============================================================
  // FRIENDSHIP DATA
  // ============================================================

  Future<void> _refreshRelationshipData() async {
    final userId = _client.auth.currentUser?.id;

    if (userId == null) return;

    final requestRows = await _client
        .from('friend_requests')
        .select('id, sender_id, receiver_id, status')
        .or('sender_id.eq.$userId,receiver_id.eq.$userId');

    final friendshipRows = await _client
        .from('friendships')
        .select('user1_id, user2_id')
        .or('user1_id.eq.$userId,user2_id.eq.$userId');

    _friendRequests = List<Map<String, dynamic>>.from(requestRows);
    _friendships = List<Map<String, dynamic>>.from(friendshipRows);
  }

  bool _isFriend(String studentId) {
    final userId = _client.auth.currentUser?.id;

    if (userId == null) return false;

    return _friendships.any((friendship) {
      final user1 = friendship['user1_id']?.toString();
      final user2 = friendship['user2_id']?.toString();

      return (user1 == userId && user2 == studentId) ||
          (user1 == studentId && user2 == userId);
    });
  }

  Map<String, dynamic>? _outgoingRequest(String studentId) {
    final userId = _client.auth.currentUser?.id;

    if (userId == null) return null;

    for (final request in _friendRequests) {
      if (request['status'] == 'pending' &&
          request['sender_id'].toString() == userId &&
          request['receiver_id'].toString() == studentId) {
        return request;
      }
    }

    return null;
  }

  Map<String, dynamic>? _incomingRequest(String studentId) {
    final userId = _client.auth.currentUser?.id;

    if (userId == null) return null;

    for (final request in _friendRequests) {
      if (request['status'] == 'pending' &&
          request['sender_id'].toString() == studentId &&
          request['receiver_id'].toString() == userId) {
        return request;
      }
    }

    return null;
  }

  // ============================================================
  // SEND FRIEND REQUEST
  // ============================================================

  Future<void> _sendFriendRequest(String studentId) async {
    final userId = _client.auth.currentUser?.id;

    if (userId == null || _busyStudentIds.contains(studentId)) return;

    setState(() {
      _busyStudentIds.add(studentId);
    });

    _refreshFriendIsland();

    try {
      await _client.from('friend_requests').insert({
        'sender_id': userId,
        'receiver_id': studentId,
        'status': 'pending',
      });

      await _refreshRelationshipData();

      if (!mounted) return;

      setState(() {});
      _refreshFriendIsland();

      _showMessage('Friend request sent.');
    } catch (error) {
      debugPrint('Sending friend request failed: $error');

      if (!mounted) return;

      _showMessage(
        'Could not send request. A request may already be pending.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyStudentIds.remove(studentId);
        });

        _refreshFriendIsland();
      }
    }
  }

  // ============================================================
  // ACCEPT FRIEND REQUEST
  // ============================================================

  Future<void> _acceptFriendRequest(
    String requestId,
    String studentId,
  ) async {
    if (_busyStudentIds.contains(studentId)) return;

    setState(() {
      _busyStudentIds.add(studentId);
    });

    _refreshFriendIsland();

    try {
      await _client.rpc(
        'accept_friend_request',
        params: {
          'request_id': requestId,
        },
      );

      await _refreshRelationshipData();

      if (!mounted) return;

      setState(() {});
      _refreshFriendIsland();

      _showMessage('You are now friends!');
    } catch (error) {
      debugPrint('Accepting friend request failed: $error');

      if (!mounted) return;

      _showMessage('Could not accept the request. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          _busyStudentIds.remove(studentId);
        });

        _refreshFriendIsland();
      }
    }
  }

  // ============================================================
  // REJECT FRIEND REQUEST
  // ============================================================

  Future<void> _rejectFriendRequest(
    String requestId,
    String studentId,
  ) async {
    if (_busyStudentIds.contains(studentId)) return;

    setState(() {
      _busyStudentIds.add(studentId);
    });

    _refreshFriendIsland();

    try {
      final userId = _client.auth.currentUser?.id;

      if (userId == null) return;

      await _client
          .from('friend_requests')
          .update({'status': 'rejected'})
          .eq('id', requestId)
          .eq('receiver_id', userId)
          .eq('status', 'pending');

      await _refreshRelationshipData();

      if (!mounted) return;

      setState(() {});
      _refreshFriendIsland();

      _showMessage('Friend request declined.');
    } catch (error) {
      debugPrint('Rejecting friend request failed: $error');

      if (!mounted) return;

      _showMessage('Could not decline the request. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          _busyStudentIds.remove(studentId);
        });

        _refreshFriendIsland();
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // MAIN SCREEN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090A0B),
      body: SafeArea(
        child: Padding(
          // Reserve space for the floating glass navigation.
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 108),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),

              const SizedBox(height: 20),

              Expanded(
                child: _buildStoryFeed(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ROAM',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 3,
                color: Color(0xFF999DA1),
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Discover',
              style: TextStyle(
                fontSize: 29,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
                color: Color(0xFFF4F4F4),
              ),
            ),
          ],
        ),

        // TWO MATCHING GLASS ACTION BUTTONS
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFindFriendsButton(),

            const SizedBox(width: 11),

            _buildCameraButton(),
          ],
        ),
      ],
    );
  }

  // ============================================================
  // GLASS HEADER BUTTON BASE
  // ============================================================

  Widget _buildGlassHeaderButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 22,
            sigmaY: 22,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.19),
                      Colors.white.withValues(alpha: 0.07),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.30),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          width: 19,
                          height: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          icon,
                          color: Colors.white,
                          size: 22,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // FIND FRIENDS BUTTON
  Widget _buildFindFriendsButton() {
    return _buildGlassHeaderButton(
      icon: Icons.person_add_alt_1_rounded,
      tooltip: 'Find friends',
      onTap: _openFriendSearch,
    );
  }

  // ADD STORY CAMERA BUTTON
  Widget _buildCameraButton() {
    return _buildGlassHeaderButton(
      icon: Icons.add_a_photo_outlined,
      tooltip: 'Add to your story',
      onTap: _openCamera,
      isLoading: _isPublishingStory,
    );
  }

  // ============================================================
  // STUDENT RESULT CARD
  // ============================================================

  Widget _buildStudentResult(Map<String, dynamic> student) {
    final studentId = student['id'].toString();

    final name = (student['full_name'] ?? 'Student').toString();
    final username = (student['username'] ?? '').toString();
    final bio = (student['bio'] ?? '').toString();
    final avatarUrl = (student['avatar_url'] ?? '').toString();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.09),
        ),
      ),
      child: Row(
        children: [
          // PROFILE PICTURE
          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xFF303538),
            child: ClipOval(
              child: avatarUrl.isNotEmpty
                  ? Image.network(
                      avatarUrl,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) {
                        return const Icon(
                          Icons.person_rounded,
                          color: Colors.white70,
                          size: 26,
                        );
                      },
                    )
                  : const Icon(
                      Icons.person_rounded,
                      color: Colors.white70,
                      size: 26,
                    ),
            ),
          ),

          const SizedBox(width: 11),

          // STUDENT INFORMATION
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),

                if (username.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    '@$username',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF999FA4),
                      fontSize: 11,
                    ),
                  ),
                ],

                if (bio.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    bio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFB4B8BB),
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(width: 8),

          // FRIEND ACTION
          _buildFriendAction(studentId),
        ],
      ),
    );
  }

  // ============================================================
  // FRIEND ACTION BUTTON / STATUS
  // ============================================================

  Widget _buildFriendAction(String studentId) {
    final isBusy = _busyStudentIds.contains(studentId);

    if (isBusy) {
      return const SizedBox(
        width: 70,
        height: 35,
        child: Center(
          child: SizedBox(
            width: 17,
            height: 17,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
        ),
      );
    }

    // ALREADY FRIENDS
    if (_isFriend(studentId)) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 9,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF287A52).withValues(alpha: 0.17),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: const Color(0xFF287A52).withValues(alpha: 0.45),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_rounded,
              size: 13,
              color: Color(0xFF75D6A1),
            ),
            SizedBox(width: 3),
            Text(
              'Friends',
              style: TextStyle(
                color: Color(0xFF75D6A1),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    // OUTGOING REQUEST
    if (_outgoingRequest(studentId) != null) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text(
          'Requested',
          style: TextStyle(
            color: Color(0xFFB5BBC0),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    // INCOMING REQUEST
    final incoming = _incomingRequest(studentId);

    if (incoming != null) {
      final requestId = incoming['id'].toString();

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 31,
            child: ElevatedButton(
              onPressed: () {
                _acceptFriendRequest(requestId, studentId);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF287A52),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text(
                'Accept',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          TextButton(
            onPressed: () {
              _rejectFriendRequest(requestId, studentId);
            },
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFB0B4B8),
              padding: const EdgeInsets.symmetric(horizontal: 7),
              minimumSize: const Size(0, 25),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Decline',
              style: TextStyle(fontSize: 9),
            ),
          ),
        ],
      );
    }

    // NO EXISTING RELATIONSHIP
    return OutlinedButton.icon(
      onPressed: () {
        _sendFriendRequest(studentId);
      },
      icon: const Icon(
        Icons.person_add_alt_1_rounded,
        size: 13,
      ),
      label: const Text('Add'),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: BorderSide(
          color: Colors.white.withValues(alpha: 0.23),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 8,
        ),
        minimumSize: const Size(0, 34),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  // ============================================================
  // STORY FEED
  // ============================================================

  Widget _buildStoryFeed() {
    if (_isLoadingStories) {
      return const Center(
        child: CircularProgressIndicator(
          color: Colors.white,
          strokeWidth: 2,
        ),
      );
    }

    if (_storyLoadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 38,
              color: Color(0xFF858A8F),
            ),
            const SizedBox(height: 12),
            const Text(
              'Could not load stories',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _loadStories,
              child: const Text(
                'Try again',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    if (_stories.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.camera_alt_outlined,
              size: 42,
              color: Color(0xFF74797E),
            ),
            const SizedBox(height: 14),
            const Text(
              'Nothing happening yet',
              style: TextStyle(
                color: Color(0xFFF0F0F0),
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Be the first to share a campus moment.',
              style: TextStyle(
                color: Color(0xFF858A8F),
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: PageView.builder(
        controller: _storyController,
        scrollDirection: Axis.vertical,
        itemCount: _stories.length,
        itemBuilder: (context, index) {
          return _buildStudentStories(
            _stories[index],
            index,
          );
        },
      ),
    );
  }

  // ============================================================
  // STUDENT STORY
  // ============================================================

  Widget _buildStudentStories(
    Map<String, dynamic> student,
    int studentIndex,
  ) {
    final images = student['images'] as List<dynamic>;
    final imageIndex = _currentImage[studentIndex] ?? 0;
    final image = images[imageIndex];

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            if (details.localPosition.dx < constraints.maxWidth / 2) {
              _previousImage(studentIndex);
            } else {
              _nextImage(studentIndex);
            }
          },
          child: _buildStoryImage(
            student,
            image,
            imageIndex,
            images.length,
          ),
        );
      },
    );
  }

  // ============================================================
  // STORY IMAGE
  // ============================================================

  Widget _buildStoryImage(
    Map<String, dynamic> student,
    Map<String, dynamic> image,
    int imageIndex,
    int totalImages,
  ) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // FULL-COLOUR PHOTO
        Image.network(
          image['image'] as String,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) {
            return Container(
              color: const Color(0xFF202326),
              child: const Icon(
                Icons.image_outlined,
                size: 60,
                color: Color(0xFF858A8F),
              ),
            );
          },
        ),

        // STORY GRADIENT
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x88000000),
                Colors.transparent,
                Color(0xAA000000),
              ],
              stops: [0, 0.42, 1],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // PROGRESS BARS
              Row(
                children: List.generate(
                  totalImages,
                  (i) => Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 2,
                      ),
                      decoration: BoxDecoration(
                        color: i <= imageIndex
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 17),

              // STUDENT DETAILS
              Row(
                children: [
                  Text(
                    student['name'] as String,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      student['department'] as String,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    image['time'] as String? ?? '',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // CAPTION
              Text(
                image['caption'] as String,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                '${imageIndex + 1} / $totalImages',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
