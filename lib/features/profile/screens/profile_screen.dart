import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:roam_campus_connect/features/profile/screens/edit_profile_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  static const Color background = Color(0xFF090909);
  static const Color cardColor = Color(0xFF171717);
  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textMuted = Color(0xFF888888);
  static const Color borderColor = Color(0xFF292929);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _department;

  bool _isLoading = true;
  String? _error;

  final ImagePicker _imagePicker = ImagePicker();
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = _supabase.auth.currentUser;

      if (user == null) {
        throw Exception('No logged-in user found.');
      }

      final profile = await _supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();

      Map<String, dynamic>? department;

      final departmentId = profile['department_id'];

      if (departmentId != null) {
        department = await _supabase
            .from('departments')
            .select('name, code')
            .eq('id', departmentId)
            .maybeSingle();
      }

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _department = department;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _changeProfilePicture() async {
    try {
      final user = _supabase.auth.currentUser;

      if (user == null) return;

      final XFile? pickedImage = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 1024,
        maxHeight: 1024,
      );

      if (pickedImage == null) return;

      setState(() => _uploadingAvatar = true);

      final file = await _compressProfileImage(pickedImage);
      final extension = 'jpg';

      final filePath =
          '${user.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.$extension';

      await _supabase.storage
          .from('profile-pictures')
          .upload(
            filePath,
            file,
            fileOptions: FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );

      final imageUrl = _supabase.storage
          .from('profile-pictures')
          .getPublicUrl(filePath);

      await _supabase
          .from('profiles')
          .update({
            'avatar_url': imageUrl,
          })
          .eq('id', user.id);

      if (!mounted) return;

      await _loadProfile();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile picture updated!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _uploadingAvatar = false);
      }
    }
  }

  String _value(dynamic value, {String fallback = 'Not added yet'}) {
    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ProfileScreen.background,
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: ProfileScreen.textPrimary,
                ),
              )
            : _error != null
            ? _buildError()
            : _buildProfile(),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 42,
              color: ProfileScreen.textMuted,
            ),
            const SizedBox(height: 16),
            const Text(
              'Could not load your profile',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: ProfileScreen.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: ProfileScreen.textMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: _loadProfile,
              style: OutlinedButton.styleFrom(
                foregroundColor: ProfileScreen.textPrimary,
                side: const BorderSide(
                  color: ProfileScreen.borderColor,
                ),
              ),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  Future<File> _compressProfileImage(XFile image) async {
    final bytes = await image.readAsBytes();

    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw Exception('Could not read selected image.');
    }

    final oriented = img.bakeOrientation(decoded);

    const targetSize = 50 * 1024;
    const dimensions = [800, 700, 600, 500, 400, 300, 200];
    const qualities = [85, 75, 65, 55, 45, 35, 25];

    Uint8List? bestResult;

    for (final dimension in dimensions) {
      final resized = img.copyResize(
        oriented,
        width: oriented.width >= oriented.height
            ? (oriented.width > dimension ? dimension : oriented.width)
            : null,
        height: oriented.height > oriented.width
            ? (oriented.height > dimension ? dimension : oriented.height)
            : null,
      );

      for (final quality in qualities) {
        final compressed = Uint8List.fromList(
          img.encodeJpg(resized, quality: quality),
        );

        bestResult = compressed;

        if (compressed.length <= targetSize) {
          final tempFile = File(
            '${Directory.systemTemp.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg',
          );

          await tempFile.writeAsBytes(compressed);
          return tempFile;
        }
      }
    }

    if (bestResult == null || bestResult.length > targetSize) {
      throw Exception(
        'Could not compress image below 50 KB. Try another image.',
      );
    }

    final tempFile = File(
      '${Directory.systemTemp.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );

    await tempFile.writeAsBytes(bestResult);
    return tempFile;
  }

  Widget _buildProfile() {
    final profile = _profile!;

    final fullName = _value(
      profile['full_name'],
      fallback: 'Your name',
    );

    final username = _value(
      profile['username'],
      fallback: 'username',
    );

    final bio = _value(
      profile['bio'],
      fallback: 'Add a little introduction about yourself.',
    );

    final departmentName = _value(_department?['name']);
    final departmentCode = _department?['code'];

    final batchYear = profile['batch_year']?.toString();
    final avatarUrl = profile['avatar_url']?.toString();

    final interests = profile['interests'] is List
        ? List<String>.from(profile['interests'])
        : <String>[];

    return RefreshIndicator(
      onRefresh: _loadProfile,
      color: ProfileScreen.textPrimary,
      backgroundColor: ProfileScreen.cardColor,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 125),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Page heading
            const Text(
              'My Profile',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: ProfileScreen.textPrimary,
                letterSpacing: -0.8,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              'YOUR CAMPUS IDENTITY',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 2,
                color: ProfileScreen.textMuted,
              ),
            ),

            const SizedBox(height: 38),

            // Profile identity
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _uploadingAvatar ? null : _changeProfilePicture,
                    child: Stack(
                      children: [
                        Container(
                          width: 124,
                          height: 124,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ProfileScreen.cardColor,
                            border: Border.all(
                              color: ProfileScreen.borderColor,
                              width: 2,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: avatarUrl != null && avatarUrl.isNotEmpty
                              ? Image.network(
                                  avatarUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.person_outline,
                                    size: 65,
                                    color: ProfileScreen.textMuted,
                                  ),
                                )
                              : const Icon(
                                  Icons.person_outline,
                                  size: 65,
                                  color: ProfileScreen.textMuted,
                                ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: ProfileScreen.textPrimary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: ProfileScreen.background,
                                width: 3,
                              ),
                            ),
                            child: _uploadingAvatar
                                ? const Padding(
                                    padding: EdgeInsets.all(9),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: ProfileScreen.background,
                                    ),
                                  )
                                : const Icon(
                                    Icons.camera_alt_outlined,
                                    size: 17,
                                    color: ProfileScreen.background,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    fullName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: ProfileScreen.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    '@$username',
                    style: const TextStyle(
                      fontSize: 14,
                      color: ProfileScreen.textMuted,
                    ),
                  ),

                  const SizedBox(height: 9),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: ProfileScreen.cardColor,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: ProfileScreen.borderColor,
                      ),
                    ),
                    child: Text(
                      departmentCode == null
                          ? departmentName
                          : '$departmentName · $departmentCode',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: ProfileScreen.textMuted,
                      ),
                    ),
                  ),

                  const SizedBox(height: 17),

                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                    ),
                    child: Text(
                      bio,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: Color(0xFFBBBBBB),
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  OutlinedButton(
                    onPressed: () async {
                      final updated = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditProfileScreen(),
                        ),
                      );

                      if (updated == true) {
                        _loadProfile();
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ProfileScreen.textPrimary,
                      side: const BorderSide(
                        color: Color(0xFF555555),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 13,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Edit Profile',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 42),

            // About section
            const _SectionTitle(title: 'About me'),

            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                color: ProfileScreen.cardColor,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: ProfileScreen.borderColor,
                ),
              ),
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.school_outlined,
                    title: 'Department',
                    value: departmentName,
                  ),

                  const SizedBox(height: 22),

                  _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    title: 'Batch year',
                    value: _value(batchYear),
                  ),

                  const SizedBox(height: 22),

                  const _InfoRow(
                    icon: Icons.location_on_outlined,
                    title: 'Campus',
                    value: 'NIT Calicut',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 34),

            // Interests section
            const _SectionTitle(title: 'Interests'),

            const SizedBox(height: 16),

            if (interests.isEmpty)
              const Text(
                'No interests added yet.',
                style: TextStyle(
                  color: ProfileScreen.textMuted,
                  fontSize: 13,
                ),
              )
            else
              Wrap(
                spacing: 9,
                runSpacing: 10,
                children: interests
                    .map(
                      (interest) => _InterestChip(
                        label: interest,
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}

// Section heading
class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: ProfileScreen.textPrimary,
        letterSpacing: -0.3,
      ),
    );
  }
}

// Information row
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
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFF222222),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: ProfileScreen.textPrimary,
            size: 19,
          ),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  color: ProfileScreen.textMuted,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ProfileScreen.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Interest chip
class _InterestChip extends StatelessWidget {
  final String label;

  const _InterestChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: ProfileScreen.cardColor,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: ProfileScreen.borderColor,
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: ProfileScreen.textPrimary,
        ),
      ),
    );
  }
}
