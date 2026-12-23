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
  });

  factory Activity.fromJson(Map<String, dynamic> json) {
    return Activity(
      id: json['id'],
      creatorId: json['creator_id'],
      type: json['type'],
      title: json['title'],
      description: json['description'],
      placeId: json['place_id'],
      locationName: json['location_name'],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      startsAt: DateTime.parse(json['starts_at']),
      endsAt: DateTime.parse(json['ends_at']),
      maxParticipants: json['max_participants'],
      status: json['status'],
    );
  }
}
