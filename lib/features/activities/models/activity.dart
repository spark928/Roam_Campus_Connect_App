class Activity {
  final String id;
  final String creatorId;
  final String type;
  final String title;
  final String? description;
  final String? placeId;
  final String locationName;
  final double? latitude;
  final double? longitude;
  final DateTime startsAt;
  final DateTime endsAt;
  final int? maxParticipants;
  final String status;

  // Original Supabase Storage paths.
  final List<String> imagePaths;

  // Details loaded from profiles and Supabase Storage.
  final String? creatorName;
  final String? creatorUsername;
  final String? creatorAvatarUrl;
  final List<String> imageUrls;

  const Activity({
    required this.id,
    required this.creatorId,
    required this.type,
    required this.title,
    this.description,
    this.placeId,
    required this.locationName,
    this.latitude,
    this.longitude,
    required this.startsAt,
    required this.endsAt,
    this.maxParticipants,
    required this.status,
    this.imagePaths = const [],
    this.creatorName,
    this.creatorUsername,
    this.creatorAvatarUrl,
    this.imageUrls = const [],
  });

  Activity copyWith({
    String? creatorName,
    String? creatorUsername,
    String? creatorAvatarUrl,
    List<String>? imageUrls,
  }) {
    return Activity(
      id: id,
      creatorId: creatorId,
      type: type,
      title: title,
      description: description,
      placeId: placeId,
      locationName: locationName,
      latitude: latitude,
      longitude: longitude,
      startsAt: startsAt,
      endsAt: endsAt,
      maxParticipants: maxParticipants,
      status: status,
      imagePaths: imagePaths,
      creatorName: creatorName ?? this.creatorName,
      creatorUsername: creatorUsername ?? this.creatorUsername,
      creatorAvatarUrl: creatorAvatarUrl ?? this.creatorAvatarUrl,
      imageUrls: imageUrls ?? this.imageUrls,
    );
  }

  factory Activity.fromJson(Map<String, dynamic> json) {
    final rawImages = json['image_paths'];

    return Activity(
      id: json['id'].toString(),
      creatorId: json['creator_id'].toString(),
      type: json['type'].toString(),
      title: json['title'].toString(),
      description: json['description']?.toString(),
      placeId: json['place_id']?.toString(),
      locationName: json['location_name']?.toString() ?? 'Unknown location',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      startsAt: DateTime.parse(json['starts_at'].toString()),
      endsAt: DateTime.parse(json['ends_at'].toString()),
      maxParticipants: (json['max_participants'] as num?)?.toInt(),
      status: json['status']?.toString() ?? 'active',
      imagePaths: rawImages is List
          ? rawImages.map((image) => image.toString()).toList()
          : [],
    );
  }
}
