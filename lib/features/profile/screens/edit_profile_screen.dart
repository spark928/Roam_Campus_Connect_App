import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _supabase = Supabase.instance.client;
  final _nameController = TextEditingController();

  static const Color background = Color(0xFF090909);
  static const Color card = Color(0xFF171717);
  static const Color white = Color(0xFFF5F5F5);
  static const Color muted = Color(0xFF888888);
  static const Color border = Color(0xFF292929);

  static const List<String> availableInterests = [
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

  List<Map<String, dynamic>> _departments = [];
  Set<String> _selectedInterests = {};

  String? _selectedDepartment;
  int? _selectedYear;

  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      final results = await Future.wait([
        _supabase
            .from('profiles')
            .select('full_name, department_id, batch_year, interests')
            .eq('id', user.id)
            .single(),
        _supabase.from('departments').select('id, name, code').order('name'),
      ]);

      final profile = results[0] as Map<String, dynamic>;
      final departments = List<Map<String, dynamic>>.from(
        results[1] as List,
      );

      if (!mounted) return;

      setState(() {
        _nameController.text = profile['full_name'] ?? '';

        _departments = departments;

        _selectedDepartment = profile['department_id']?.toString();

        _selectedYear = profile['batch_year'] as int?;

        _selectedInterests = Set<String>.from(
          profile['interests'] ?? [],
        );

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _showMessage('Please enter your name');
      return;
    }

    if (_selectedDepartment == null) {
      _showMessage('Please select your department');
      return;
    }

    if (_selectedYear == null) {
      _showMessage('Please select your batch year');
      return;
    }

    setState(() => _saving = true);

    try {
      final user = _supabase.auth.currentUser!;

      await _supabase
          .from('profiles')
          .update({
            'full_name': name,
            'department_id': _selectedDepartment,
            'batch_year': _selectedYear,
            'interests': _selectedInterests.toList(),
          })
          .eq('id', user.id);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not save changes: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: card,
      ),
    );
  }

  void _toggleInterest(String interest) {
    setState(() {
      if (_selectedInterests.contains(interest)) {
        _selectedInterests.remove(interest);
      } else {
        _selectedInterests.add(interest);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: white,
        elevation: 0,
        title: const Text(
          'Edit Profile',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: white),
            )
          : _error != null
          ? Center(
              child: Text(
                'Could not load profile\n$_error',
                textAlign: TextAlign.center,
                style: const TextStyle(color: white),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _heading('Basic information'),
                  const SizedBox(height: 18),

                  _fieldLabel('Full name'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    style: const TextStyle(color: white),
                    decoration: _decoration('Enter your full name'),
                  ),

                  const SizedBox(height: 26),

                  _fieldLabel('Department'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedDepartment,
                    isExpanded: true,
                    dropdownColor: card,
                    style: const TextStyle(color: white),
                    decoration: _decoration('Select department'),
                    items: _departments.map((department) {
                      return DropdownMenuItem<String>(
                        value: department['id'].toString(),
                        child: Text(
                          '${department['name']} (${department['code']})',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedDepartment = value);
                    },
                  ),
                  const SizedBox(height: 26),

                  _fieldLabel('Batch year'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    value: _selectedYear,
                    dropdownColor: card,
                    style: const TextStyle(color: white),
                    decoration: _decoration('Select batch year'),
                    items: List.generate(9, (index) {
                      final year = DateTime.now().year - 4 + index;
                      return DropdownMenuItem(
                        value: year,
                        child: Text(year.toString()),
                      );
                    }),
                    onChanged: (value) {
                      setState(() => _selectedYear = value);
                    },
                  ),

                  const SizedBox(height: 36),

                  _heading('Your interests'),
                  const SizedBox(height: 7),
                  const Text(
                    'Choose the things you enjoy.',
                    style: TextStyle(
                      color: muted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 18),

                  Wrap(
                    spacing: 10,
                    runSpacing: 12,
                    children: availableInterests.map((interest) {
                      final selected = _selectedInterests.contains(interest);

                      return GestureDetector(
                        onTap: () => _toggleInterest(interest),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? white : card,
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: selected ? white : border,
                            ),
                          ),
                          child: Text(
                            interest,
                            style: TextStyle(
                              color: selected ? background : white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 42),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: white,
                        foregroundColor: background,
                        disabledBackgroundColor: muted,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 21,
                              height: 21,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: background,
                              ),
                            )
                          : const Text(
                              'Save Changes',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _heading(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: white,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _fieldLabel(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: muted,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: muted),
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: white),
      ),
    );
  }
}
