import 'dart:convert';

import 'package:uuid/uuid.dart';

class FrameSettings {
  const FrameSettings({
    required this.frameId,
    required this.frameName,
    required this.secondsPerSlide,
    required this.shuffle,
    required this.autoStart,
    this.albumId,
  });

  final String frameId;
  final String? albumId;
  final String frameName;
  final int secondsPerSlide;
  final bool shuffle;
  final bool autoStart;

  static const secondChoices = <int>[5, 10, 15, 30, 60];

  factory FrameSettings.fresh() {
    return FrameSettings(
      frameId: const Uuid().v4(),
      frameName: 'Frame',
      secondsPerSlide: 10,
      shuffle: true,
      autoStart: true,
    );
  }

  FrameSettings copyWith({
    String? frameId,
    String? albumId,
    bool clearAlbum = false,
    String? frameName,
    int? secondsPerSlide,
    bool? shuffle,
    bool? autoStart,
  }) {
    return FrameSettings(
      frameId: frameId ?? this.frameId,
      albumId: clearAlbum ? null : (albumId ?? this.albumId),
      frameName: frameName ?? this.frameName,
      secondsPerSlide: secondsPerSlide ?? this.secondsPerSlide,
      shuffle: shuffle ?? this.shuffle,
      autoStart: autoStart ?? this.autoStart,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'frameId': frameId,
      'albumId': albumId,
      'frameName': frameName,
      'secondsPerSlide': secondsPerSlide,
      'shuffle': shuffle,
      'autoStart': autoStart,
    };
  }

  factory FrameSettings.fromJson(Map<String, dynamic> json) {
    final seconds = json['secondsPerSlide'];
    final parsedSeconds = seconds is int ? seconds : int.tryParse('$seconds');
    return FrameSettings(
      frameId: json['frameId'] as String? ?? const Uuid().v4(),
      albumId: json['albumId'] as String?,
      frameName: (json['frameName'] as String?)?.trim().isNotEmpty == true
          ? (json['frameName'] as String).trim()
          : 'Frame',
      secondsPerSlide: secondChoices.contains(parsedSeconds)
          ? parsedSeconds!
          : 10,
      shuffle: json['shuffle'] as bool? ?? true,
      autoStart: json['autoStart'] as bool? ?? true,
    );
  }

  static FrameSettings decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return FrameSettings.fresh();
    return FrameSettings.fromJson(Map<String, dynamic>.from(decoded));
  }
}
