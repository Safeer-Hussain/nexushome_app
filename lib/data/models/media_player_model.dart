import '../../domain/entities/media_player_entity.dart';

class MediaPlayerModel extends MediaPlayerEntity {
  const MediaPlayerModel({
    required super.id,
    required super.name,
    required super.room,
    super.protocol,
    super.isPowered,
    super.isPlaying,
    super.isMuted,
    super.volume,
    super.groupId,
    super.groupName,
    super.isGroupLeader,
    super.trackTitle,
    super.artistName,
    super.latencyDriftMs,
    required super.updatedAt,
  });

  factory MediaPlayerModel.fromMap(Map<String, dynamic> map) {
    return MediaPlayerModel(
      id: map['id'] as String,
      name: map['name'] as String,
      room: map['room'] as String,
      protocol: map['protocol'] as String? ?? 'Matter Cast 1.3',
      isPowered: (map['is_powered'] as int? ?? 1) == 1,
      isPlaying: (map['is_playing'] as int? ?? 0) == 1,
      isMuted: (map['is_muted'] as int? ?? 0) == 1,
      volume: (map['volume'] as int? ?? 45).clamp(0, 100),
      groupId: map['group_id'] as String?,
      groupName: map['group_name'] as String?,
      isGroupLeader: (map['is_group_leader'] as int? ?? 0) == 1,
      trackTitle:
          map['track_title'] as String? ?? 'Glass Pavilion (Spatial Mix)',
      artistName: map['artist_name'] as String? ?? 'Nexus Ambient Ensemble',
      latencyDriftMs: (map['latency_drift_ms'] as num?)?.toDouble() ?? 0.0,
      updatedAt:
          map['updated_at'] as int? ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'room': room,
      'protocol': protocol,
      'is_powered': isPowered ? 1 : 0,
      'is_playing': isPlaying ? 1 : 0,
      'is_muted': isMuted ? 1 : 0,
      'volume': volume,
      'group_id': groupId,
      'group_name': groupName,
      'is_group_leader': isGroupLeader ? 1 : 0,
      'track_title': trackTitle,
      'artist_name': artistName,
      'latency_drift_ms': latencyDriftMs,
      'updated_at': updatedAt,
    };
  }

  factory MediaPlayerModel.fromEntity(MediaPlayerEntity entity) {
    return MediaPlayerModel(
      id: entity.id,
      name: entity.name,
      room: entity.room,
      protocol: entity.protocol,
      isPowered: entity.isPowered,
      isPlaying: entity.isPlaying,
      isMuted: entity.isMuted,
      volume: entity.volume,
      groupId: entity.groupId,
      groupName: entity.groupName,
      isGroupLeader: entity.isGroupLeader,
      trackTitle: entity.trackTitle,
      artistName: entity.artistName,
      latencyDriftMs: entity.latencyDriftMs,
      updatedAt: entity.updatedAt,
    );
  }
}
