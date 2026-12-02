class Album {
  const Album({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.pin,
    required this.createdAt,
    this.photoCount = 0,
  });

  final String id;
  final String name;
  final String ownerId;
  final String pin;
  final DateTime createdAt;
  final int photoCount;

  bool isOwner(String userId) => ownerId == userId;

  Album copyWith({int? photoCount}) {
    return Album(
      id: id,
      name: name,
      ownerId: ownerId,
      pin: pin,
      createdAt: createdAt,
      photoCount: photoCount ?? this.photoCount,
    );
  }

  factory Album.fromJson(Map<String, dynamic> json) {
    return Album(
      id: json['id'] as String,
      name: json['name'] as String,
      ownerId: json['owner_id'] as String,
      pin: json['pin'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      photoCount: json['photo_count'] as int? ?? 0,
    );
  }
}
