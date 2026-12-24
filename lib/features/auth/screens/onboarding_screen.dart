import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:roam_campus_connect/features/navigation/screens/main_navigation_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  final PageController _pageController = PageController();
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _bioController;

  int _currentPage = 0;

  String? _departmentId;
  String? _gender;
  int? _batchYear;

  List<Map<String, dynamic>> _departments = [];

  final Set<String> _selectedInterests = {};

  bool _loadingDepartments = true;
  bool _saving = false;
  String? _error;

  final List<String> _interests = [
    'Football',
    'Cricket',
    'Basketball',
    'Badminton',
    'Music',
    'Photography',
    'Art',
    'Coding',
    'Gaming',
    'Robotics',
    'Movies',
    'Travel',
    'Fitness',
    'Dance',
    'Entrepreneurship',
    'Reading',
    'Design',
    'Technology',
  ];

  final List<Map<String, dynamic>> _introPages = [
    {
      'title': 'Your campus, your world.',
      'subtitle':
          'Explore NIT Calicut, discover places and see what is happening around you.',
      'icon': Icons.explore_rounded,
      'color': const Color(0xFF52796F),
    },
    {
      'title': 'Find your people.',
      'subtitle':
          'Meet fellow students, discover shared interests and make campus memories.',
      'icon': Icons.people_alt_rounded,
      'color': const Color(0xFF6B8F71),
    },
  ];

  User get _user => _supabase.auth.currentUser!;

  String get _email => _user.email ?? '';

  String get _avatarUrl {
    final metadata = _user.userMetadata ?? {};
    return (metadata['avatar_url'] ?? metadata['picture'] ?? '').toString();
  }

  @override
  void initState() {
    super.initState();

    final metadata = _user.userMetadata ?? {};

    final googleName = metadata['full_name'] ?? metadata['name'] ?? '';

    _nameController = TextEditingController(
      text: googleName.toString(),
    );

    final suggestedUsername = googleName
        .toString()
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');

    _usernameController = TextEditingController(
      text: suggestedUsername,
    );

    _bioController = TextEditingController();

    _fetchDepartments();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();

    super.dispose();
  }

  // FETCH DEPARTMENTS

  Future<void> _fetchDepartments() async {
    try {
      final response = await _supabase
          .from('departments')
          .select('id, name, code')
          .order('name');

      if (!mounted) return;

      setState(() {
        _departments = List<Map<String, dynamic>>.from(response);
        _loadingDepartments = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingDepartments = false;
        _error = 'Could not load departments. Please try again.';
      });

      debugPrint('Department loading error: $e');
    }
  }

  // PAGE NAVIGATION

  void _nextPage() {
    if (_currentPage == 2) {
      if (!_formKey.currentState!.validate()) return;
    }

    if (_currentPage < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  // SAVE PROFILE

  Future<void> _completeOnboarding() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) {
      _pageController.animateToPage(
        2,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final userId = _user.id;

      await _supabase.from('profiles').upsert({
        'id': userId,
        'full_name': _nameController.text.trim(),
        'username': _usernameController.text.trim(),
        'gender': _gender,
        'department_id': _departmentId,
        'batch_year': _batchYear,
        'bio': _bioController.text.trim().isEmpty
            ? null
            : _bioController.text.trim(),
        'avatar_url': _avatarUrl.isEmpty ? null : _avatarUrl,
        'interests': _selectedInterests.toList(),
        'onboarding_completed': true,
      });

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const MainNavigationScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      debugPrint('Profile save error: $e');

      if (!mounted) return;

      setState(() {
        _error = 'Could not save your profile. Please try again.';
        _saving = false;
      });
    }
  }

  // MAIN BUILD

  @override
  Widget build(BuildContext context) {
    const totalPages = 4;
    final isLastPage = _currentPage == totalPages - 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9F6),
      body: SafeArea(
        child: Column(
          children: [
            // TOP NAVIGATION

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_currentPage > 0)
                    IconButton(
                      onPressed: () {
                        _pageController.previousPage(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                        );
                      },
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    )
                  else
                    const SizedBox(width: 48),

                  Text(
                    'ROAM',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 4,
                      color: Colors.grey.shade800,
                    ),
                  ),

                  if (_currentPage < 2)
                    TextButton(
                      onPressed: () {
                        _pageController.animateToPage(
                          2,
                          duration: const Duration(milliseconds: 450),
                          curve: Curves.easeOutCubic,
                        );
                      },
                      child: const Text('Skip'),
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),

            // PAGES
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                    _error = null;
                  });
                },
                children: [
                  _buildIntroPage(0),
                  _buildIntroPage(1),
                  _buildProfilePage(),
                  _buildInterestsPage(),
                ],
              ),
            ),

            // BOTTOM CONTROLS
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: List.generate(
                      totalPages,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.only(right: 7),
                        height: 8,
                        width: _currentPage == index ? 24 : 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? const Color(0xFF52796F)
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),

                  FilledButton(
                    onPressed: _saving ? null : _nextPage,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF52796F),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(isLastPage ? 'Let’s go!' : 'Next'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // INTRO SLIDES

  Widget _buildIntroPage(int index) {
    final page = _introPages[index];
    final color = page['color'] as Color;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 190,
            width: 190,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              page['icon'] as IconData,
              size: 85,
              color: color,
            ),
          ),

          const SizedBox(height: 45),

          Text(
            page['title'] as String,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.w800,
              color: Color(0xFF29352F),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            page['subtitle'] as String,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  // PROFILE PAGE

  Widget _buildProfilePage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Let’s get to know you.',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                color: Color(0xFF29352F),
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Set up your campus identity.',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade600,
              ),
            ),

            const SizedBox(height: 28),

            // GOOGLE PROFILE PICTURE
            Center(
              child: CircleAvatar(
                radius: 43,
                backgroundColor: const Color(0xFFE3EAE4),
                backgroundImage: _avatarUrl.isNotEmpty
                    ? NetworkImage(_avatarUrl)
                    : null,
                child: _avatarUrl.isEmpty
                    ? const Icon(
                        Icons.person_rounded,
                        size: 42,
                        color: Color(0xFF52796F),
                      )
                    : null,
              ),
            ),

            const SizedBox(height: 22),

            // EMAIL
            _fieldLabel('Email'),

            TextFormField(
              initialValue: _email,
              readOnly: true,
              decoration: _decoration(
                'Google account',
                Icons.email_outlined,
              ),
            ),

            const SizedBox(height: 18),

            // FULL NAME
            _fieldLabel('Full name'),

            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: _decoration(
                'Your full name',
                Icons.person_outline_rounded,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter your name';
                }
                return null;
              },
            ),

            const SizedBox(height: 18),

            // USERNAME
            _fieldLabel('Username'),

            TextFormField(
              controller: _usernameController,
              decoration: _decoration(
                'Choose a username',
                Icons.alternate_email_rounded,
              ),
              validator: (value) {
                if (value == null || value.trim().length < 3) {
                  return 'Username must have at least 3 characters';
                }

                if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value.trim())) {
                  return 'Use only letters, numbers and underscores';
                }

                return null;
              },
            ),

            const SizedBox(height: 18),

            // GENDER
            _fieldLabel('Gender'),

            DropdownButtonFormField<String>(
              value: _gender,
              isExpanded: true,
              decoration: _decoration(
                'Select your gender',
                Icons.person_outline_rounded,
              ),
              items: const [
                DropdownMenuItem(
                  value: 'male',
                  child: Text('Male'),
                ),
                DropdownMenuItem(
                  value: 'female',
                  child: Text('Female'),
                ),
                DropdownMenuItem(
                  value: 'other',
                  child: Text('Other'),
                ),
                DropdownMenuItem(
                  value: 'prefer_not_to_say',
                  child: Text('Prefer not to say'),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  _gender = value;
                });
              },
              validator: (value) {
                if (value == null) {
                  return 'Please select your gender';
                }
                return null;
              },
            ),

            const SizedBox(height: 18),

            // DEPARTMENT
            _fieldLabel('Department'),

            DropdownButtonFormField<String>(
              value: _departmentId,
              isExpanded: true,
              decoration: _decoration(
                'Select your department',
                Icons.school_outlined,
              ),
              items: _departments.map((department) {
                return DropdownMenuItem<String>(
                  value: department['id'].toString(),
                  child: Text(
                    department['name'].toString(),
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: _loadingDepartments
                  ? null
                  : (value) {
                      setState(() {
                        _departmentId = value;
                      });
                    },
              validator: (value) {
                return value == null ? 'Please select your department' : null;
              },
            ),

            if (_loadingDepartments)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(),
              ),

            const SizedBox(height: 18),

            // ADMISSION YEAR
            _fieldLabel('Admission year'),

            DropdownButtonFormField<int>(
              value: _batchYear,
              decoration: _decoration(
                'Select your batch',
                Icons.calendar_month_outlined,
              ),
              items: List.generate(7, (index) {
                final year = DateTime.now().year - index;

                return DropdownMenuItem<int>(
                  value: year,
                  child: Text(year.toString()),
                );
              }),
              onChanged: (value) {
                setState(() {
                  _batchYear = value;
                });
              },
              validator: (value) {
                return value == null ? 'Please select your batch' : null;
              },
            ),

            const SizedBox(height: 18),

            // BIO
            _fieldLabel('About you (optional)'),

            TextFormField(
              controller: _bioController,
              maxLines: 3,
              maxLength: 150,
              decoration: _decoration(
                'A little about yourself...',
                Icons.edit_outlined,
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(
                  color: Colors.red,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // INTERESTS PAGE

  Widget _buildInterestsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'What are you into?',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Color(0xFF29352F),
            ),
          ),

          const SizedBox(height: 10),

          Text(
            'Choose the things you enjoy. This helps you find people with similar interests.',
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: Colors.grey.shade600,
            ),
          ),

          const SizedBox(height: 28),

          Wrap(
            spacing: 10,
            runSpacing: 12,
            children: _interests.map((interest) {
              final selected = _selectedInterests.contains(interest);

              return ChoiceChip(
                label: Text(interest),
                selected: selected,
                onSelected: (value) {
                  setState(() {
                    if (value) {
                      _selectedInterests.add(interest);
                    } else {
                      _selectedInterests.remove(interest);
                    }
                  });
                },
                selectedColor: const Color(0xFFDCE9DF),
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: selected
                      ? const Color(0xFF52796F)
                      : Colors.grey.shade300,
                ),
                labelStyle: TextStyle(
                  color: selected
                      ? const Color(0xFF365C4F)
                      : Colors.grey.shade800,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 22),

          Text(
            '${_selectedInterests.length} interests selected',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
            ),
          ),

          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(
                color: Colors.red,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // REUSABLE FORM STYLES

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Color(0xFF39463F),
        ),
      ),
    );
  }

  InputDecoration _decoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(
        icon,
        color: const Color(0xFF668575),
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: Colors.grey.shade200,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: Colors.grey.shade300,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: Color(0xFF52796F),
          width: 1.5,
        ),
      ),
    );
  }
}
