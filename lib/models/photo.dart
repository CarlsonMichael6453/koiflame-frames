class Photo {
  const Photo({
    required this.id,
    required this.albumId,
    required this.storagePath,
    required this.uploadedBy,
    required this.createdAt,
    this.signedUrl,
  });

  final String id;
  final String albumId;
  final String storagePath;
  final String uploadedBy;
  final DateTime createdAt;
  final String? signedUrl;

  Photo copyWith({String? signedUrl}) {
    return Photo(
      id: id,
      albumId: albumId,
      storagePath: storagePath,
      uploadedBy: uploadedBy,
      createdAt: createdAt,
      signedUrl: signedUrl ?? this.signedUrl,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'album_id': albumId,
      'storage_path': storagePath,
      'uploaded_by': uploadedBy,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Photo.fromJson(Map<String, dynamic> json) {
    return Photo(
      id: json['id'] as String,
      albumId: json['album_id'] as String,
      storagePath: json['storage_path'] as String,
      uploadedBy: json['uploaded_by'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  static Photo? tryParse(Map<String, dynamic> json) {
    try {
      return Photo.fromJson(json);
    } catch (_) {
      return null;
    }
  }
}
