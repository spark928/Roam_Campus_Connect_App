import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/activity.dart';

class ActivityService {
  final SupabaseClient _client = Supabase.instance.client;

  static const String _bucketName = 'event-images';

  // Fetch activities, organisers and their images.
  Future<List<Activity>> fetchActivities() async {
    // Fetch all active activities.
    final response = await _client
        .from('activities')
        .select()
        .eq('status', 'active')
        .order('starts_at');

    final activities = (response as List)
        .map((json) => Activity.fromJson(json))
        .toList();

    if (activities.isEmpty) {
      return [];
    }

    // Collect the IDs of the students who created these activities.
    final creatorIds = activities
        .map((activity) => activity.creatorId)
        .toSet()
        .toList();

    // Fetch organiser information from profiles.
    final profileResponse = await _client
        .from('profiles')
        .select('id, full_name, username, avatar_url')
        .inFilter('id', creatorIds);

    final profiles = <String, Map<String, dynamic>>{};

    for (final profile in profileResponse as List) {
      profiles[profile['id'].toString()] = Map<String, dynamic>.from(profile);
    }

    // Attach organiser details and image URLs to each activity.
    final enrichedActivities = <Activity>[];

    for (final activity in activities) {
      final profile = profiles[activity.creatorId];

      final imageUrls = <String>[];

      for (final imagePath in activity.imagePaths) {
        try {
          final imageUrl = await _client.storage
              .from(_bucketName)
              .createSignedUrl(imagePath, 3600);

          imageUrls.add(imageUrl);
        } catch (e) {
          // Skip an image if its URL cannot be generated.
          print('Could not load activity image: $e');
        }
      }

      enrichedActivities.add(
        activity.copyWith(
          creatorName: profile?['full_name']?.toString(),
          creatorUsername: profile?['username']?.toString(),
          creatorAvatarUrl: profile?['avatar_url']?.toString(),
          imageUrls: imageUrls,
        ),
      );
    }

    return enrichedActivities;
  }

  Future<String> createActivity({
    required String type,
    required String title,
    required String description,
    required String locationName,
    required double latitude,
    required double longitude,
    required DateTime startsAt,
    required DateTime endsAt,
    int? maxParticipants,
    List<String> imageFilePaths = const [],
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    if (type != 'event' && type != 'hangout') {
      throw Exception('Invalid activity type.');
    }

    if (endsAt.isBefore(startsAt) || endsAt.isAtSameMomentAs(startsAt)) {
      throw Exception('End time must be after start time.');
    }

    if (type == 'event' && imageFilePaths.length > 2) {
      throw Exception('You can upload a maximum of 2 event images.');
    }

    if (type == 'hangout' && imageFilePaths.isNotEmpty) {
      throw Exception('Hangouts do not support images yet.');
    }

    final uploadedPaths = <String>[];
    String? activityId;

    try {
      // Create the activity first to obtain its ID.
      final inserted = await _client
          .from('activities')
          .insert({
            'creator_id': user.id,
            'type': type,
            'title': title.trim(),
            'description': description.trim(),
            'location_name': locationName,
            'latitude': latitude,
            'longitude': longitude,
            'starts_at': startsAt.toUtc().toIso8601String(),
            'ends_at': endsAt.toUtc().toIso8601String(),
            'max_participants': maxParticipants,
            'image_paths': <String>[],
            'status': 'active',
          })
          .select('id')
          .single();

      activityId = inserted['id'].toString();

      // Upload event images.
      for (int i = 0; i < imageFilePaths.length; i++) {
        final file = File(imageFilePaths[i]);

        if (!await file.exists()) {
          throw Exception('Selected image could not be found.');
        }

        final extension = imageFilePaths[i].split('.').last.toLowerCase();

        const allowedExtensions = [
          'jpg',
          'jpeg',
          'png',
          'webp',
        ];

        if (!allowedExtensions.contains(extension)) {
          throw Exception(
            'Only JPG, PNG and WebP images are supported.',
          );
        }

        final contentType = extension == 'png'
            ? 'image/png'
            : extension == 'webp'
            ? 'image/webp'
            : 'image/jpeg';

        final storagePath = '${user.id}/$activityId/image_${i + 1}.$extension';

        await _client.storage
            .from(_bucketName)
            .uploadBinary(
              storagePath,
              await file.readAsBytes(),
              fileOptions: FileOptions(
                contentType: contentType,
                upsert: false,
              ),
            );

        uploadedPaths.add(storagePath);
      }

      // Save uploaded image paths in the activity row.
      if (uploadedPaths.isNotEmpty) {
        await _client
            .from('activities')
            .update({
              'image_paths': uploadedPaths,
            })
            .eq('id', activityId);
      }

      return activityId;
    } catch (e) {
      // Clean up partial uploads and activity if creation fails.
      if (uploadedPaths.isNotEmpty) {
        try {
          await _client.storage.from(_bucketName).remove(uploadedPaths);
        } catch (_) {}
      }

      if (activityId != null) {
        try {
          await _client.from('activities').delete().eq('id', activityId);
        } catch (_) {}
      }

      throw Exception('Could not create activity: $e');
    }
  }
}
