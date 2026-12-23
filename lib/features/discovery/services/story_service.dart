import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

class StoryService {
  final SupabaseClient _client = Supabase.instance.client;

  static const String _bucket = 'student-stories';
  static const int _targetSize = 50 * 1024;

  // --------------------------------------------------
  // COMPRESS IMAGE TO APPROXIMATELY 50 KB
  // --------------------------------------------------

  Future<Uint8List> compressImage(XFile photo) async {
    final originalBytes = await photo.readAsBytes();

    final decoded = img.decodeImage(originalBytes);

    if (decoded == null) {
      throw Exception('Could not process captured image.');
    }

    final oriented = img.bakeOrientation(decoded);

    Uint8List? bestResult;

    final dimensions = [720, 640, 560, 480, 400, 320, 240, 160];
    final qualities = [80, 70, 60, 50, 40];

    for (final width in dimensions) {
      final resized = img.copyResize(
        oriented,
        width: width,
      );

      for (final quality in qualities) {
        final compressed = Uint8List.fromList(
          img.encodeJpg(
            resized,
            quality: quality,
          ),
        );

        if (bestResult == null || compressed.length < bestResult.length) {
          bestResult = compressed;
        }

        if (compressed.length <= _targetSize) {
          return compressed;
        }
      }
    }

    // If 2 KB isn't achievable, return the smallest result.
    return bestResult!;
  }

  // --------------------------------------------------
  // PUBLISH MULTIPLE PHOTOS
  // --------------------------------------------------

  Future<void> publishPhotos(
    List<XFile> photos, {
    List<String> captions = const [],
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in to publish a story.');
    }

    if (photos.isEmpty || photos.length > 4) {
      throw Exception('You can publish between 1 and 4 photos.');
    }

    final uploadedPaths = <String>[];
    String? groupId;

    try {
      // Create one group for this upload session.
      final group = await _client
          .from('story_groups')
          .insert({
            'user_id': user.id,
          })
          .select('id')
          .single();

      groupId = group['id'] as String;

      for (int i = 0; i < photos.length; i++) {
        // Compress the original capture.
        final compressed = await compressImage(photos[i]);

        if (compressed.length > 100 * 1024) {
          throw Exception('IMAGE_TOO_LARGE: Image exceeds 100 KB.');
        }

        final fileName = '${DateTime.now().microsecondsSinceEpoch}_$i.jpg';

        final path = '${user.id}/$groupId/$fileName';

        // Upload to private Storage.
        await _client.storage
            .from(_bucket)
            .uploadBinary(
              path,
              compressed,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: false,
              ),
            );

        uploadedPaths.add(path);

        // Save individual photo and its caption.
        final caption = i < captions.length ? captions[i].trim() : '';

        await _client.from('story_items').insert({
          'group_id': groupId,
          'image_path': path,
          'caption': caption,
          'position': i + 1,
        });
      }
    } catch (error) {
      // Clean up partial uploads if publishing fails.
      if (uploadedPaths.isNotEmpty) {
        try {
          await _client.storage.from(_bucket).remove(uploadedPaths);
        } catch (cleanupError) {
          // Preserve the original publishing error.
        }
      }

      if (groupId != null) {
        try {
          await _client.from('story_groups').delete().eq('id', groupId);
        } catch (cleanupError) {
          // Preserve the original publishing error.
        }
      }

      rethrow;
    }
  }

  // --------------------------------------------------
  // FETCH ACTIVE STORIES
  // --------------------------------------------------

  Future<List<Map<String, dynamic>>> fetchActiveStories() async {
    final now = DateTime.now().toUtc().toIso8601String();

    // 1. Fetch all story groups.
    final groupResponse = await _client
        .from('story_groups')
        .select('id, user_id, created_at')
        .order('created_at', ascending: false);

    final groups = List<Map<String, dynamic>>.from(groupResponse);

    if (groups.isEmpty) return [];

    // Map each group to its owner.
    final groupOwnerMap = {
      for (final group in groups)
        group['id'].toString(): group['user_id'].toString(),
    };

    final groupIds = groupOwnerMap.keys.toList();

    // 2. Fetch every unexpired photo.
    final itemResponse = await _client
        .from('story_items')
        .select(
          'id, group_id, image_path, caption, position, created_at, expires_at',
        )
        .inFilter('group_id', groupIds)
        .gt('expires_at', now)
        .order('created_at', ascending: false);

    final items = List<Map<String, dynamic>>.from(itemResponse);

    if (items.isEmpty) return [];

    // 3. Get student profiles.
    final userIds = groupOwnerMap.values.toSet().toList();

    final profileResponse = await _client
        .from('profiles')
        .select('id, full_name, username, department_id')
        .inFilter('id', userIds);

    final profiles = List<Map<String, dynamic>>.from(profileResponse);

    final profileMap = {
      for (final profile in profiles) profile['id'].toString(): profile,
    };

    // 4. Get department names.
    final departmentIds = profiles
        .map((profile) => profile['department_id'])
        .where((id) => id != null)
        .map((id) => id.toString())
        .toSet()
        .toList();

    final Map<String, String> departmentMap = {};

    if (departmentIds.isNotEmpty) {
      final departmentResponse = await _client
          .from('departments')
          .select('id, name')
          .inFilter('id', departmentIds);

      for (final department in departmentResponse) {
        departmentMap[department['id'].toString()] = department['name']
            .toString();
      }
    }

    // 5. Group photos by student instead of upload session.
    final Map<String, List<Map<String, dynamic>>> studentItems = {};

    for (final item in items) {
      final groupId = item['group_id'].toString();
      final userId = groupOwnerMap[groupId];

      if (userId == null) continue;

      studentItems.putIfAbsent(userId, () => []);
      studentItems[userId]!.add(item);
    }

    // 6. Build one story bubble per student.
    final result = <Map<String, dynamic>>[];

    for (final entry in studentItems.entries) {
      final userId = entry.key;
      final studentPhotos = entry.value;

      final profile = profileMap[userId];

      final fullName = profile?['full_name']?.toString();
      final username = profile?['username']?.toString();
      final departmentId = profile?['department_id']?.toString();

      final studentName = (fullName != null && fullName.isNotEmpty)
          ? fullName
          : (username ?? 'Student');

      final department = departmentMap[departmentId] ?? 'NIT Calicut';

      // Photos are oldest first.
      studentPhotos.sort((a, b) {
        return DateTime.parse(
          a['created_at'].toString(),
        ).compareTo(DateTime.parse(b['created_at'].toString()));
      });
      final storyImages = <Map<String, dynamic>>[];

      for (final item in studentPhotos) {
        final path = item['image_path'].toString();

        final signedUrl = await _client.storage
            .from(_bucket)
            .createSignedUrl(path, 3600);

        storyImages.add({
          'id': item['id'],
          'image': signedUrl,
          'caption': item['caption'] ?? '',
          'position': item['position'],
          'time': _timeAgo(item['created_at'].toString()),
        });
      }

      result.add({
        'id': userId,
        'user_id': userId,
        'name': studentName,
        'department': department,
        'time': _timeAgo(studentPhotos.last['created_at'].toString()),
        'images': storyImages,
      });
    }

    return result;
  }

  // --------------------------------------------------
  // DELETE INDIVIDUAL PHOTO
  // --------------------------------------------------

  Future<void> deleteStoryItem(String itemId) async {
    // Get the image path before deleting its database record.
    final item = await _client
        .from('story_items')
        .select('id, image_path')
        .eq('id', itemId)
        .single();

    final imagePath = item['image_path'].toString();

    // Delete the database record first.
    await _client.from('story_items').delete().eq('id', itemId);

    // Then delete the actual Storage object.
    await _client.storage.from(_bucket).remove([imagePath]);
  }

  // --------------------------------------------------
  // TIME FORMAT
  // --------------------------------------------------

  String _timeAgo(String timestamp) {
    final createdAt = DateTime.parse(timestamp).toLocal();
    final difference = DateTime.now().difference(createdAt);

    if (difference.inMinutes < 1) return 'Just now';

    if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    }

    if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    }

    return '${difference.inDays}d ago';
  }
}
