class MediaPlayerEntity {
  final String id;
  final String name;
  final String room;
  final String protocol;
  final bool isPowered;
  final bool isPlaying;
  final bool isMuted;
  final int volume; // 0 - 100
  final String? groupId;
  final String? groupName;
  final bool isGroupLeader;
  final String trackTitle;
  final String artistName;
  final double latencyDriftMs; // 0.0 ms when synchronized via Matter Cast PTP
  final int updatedAt;

  const MediaPlayerEntity({
    required this.id,
    required this.name,
    required this.room,
    this.protocol = 'Matter Cast 1.3',
    this.isPowered = true,
    this.isPlaying = false,
    this.isMuted = false,
    this.volume = 45,
    this.groupId,
    this.groupName,
    this.isGroupLeader = false,
    this.trackTitle = 'Glass Pavilion (Spatial Mix)',
    this.artistName = 'Nexus Ambient Ensemble',
    this.latencyDriftMs = 0.0,
    required this.updatedAt,
  });

  bool get isGrouped => groupId != null && groupId!.isNotEmpty;

  MediaPlayerEntity copyWith({
    String? id,
    String? name,
    String? room,
    String? protocol,
    bool? isPowered,
    bool? isPlaying,
    bool? isMuted,
    int? volume,
    String? groupId,
    String? groupName,
    bool clearGroup = false,
    bool? isGroupLeader,
    String? trackTitle,
    String? artistName,
    double? latencyDriftMs,
    int? updatedAt,
  }) {
    return MediaPlayerEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      room: room ?? this.room,
      protocol: protocol ?? this.protocol,
      isPowered: isPowered ?? this.isPowered,
      isPlaying: isPlaying ?? this.isPlaying,
      isMuted: isMuted ?? this.isMuted,
      volume: (volume ?? this.volume).clamp(0, 100),
      groupId: clearGroup ? null : (groupId ?? this.groupId),
      groupName: clearGroup ? null : (groupName ?? this.groupName),
      isGroupLeader: clearGroup ? false : (isGroupLeader ?? this.isGroupLeader),
      trackTitle: trackTitle ?? this.trackTitle,
      artistName: artistName ?? this.artistName,
      latencyDriftMs: latencyDriftMs ?? this.latencyDriftMs,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class AudioGroupSummary {
  final String groupId;
  final String groupName;
  final List<MediaPlayerEntity> members;
  final int masterVolume;
  final bool isPlaying;
  final double maxDriftMs;

  const AudioGroupSummary({
    required this.groupId,
    required this.groupName,
    required this.members,
    required this.masterVolume,
    required this.isPlaying,
    required this.maxDriftMs,
  });

  int get memberCount => members.length;
  bool get isZeroDriftSynced => maxDriftMs <= 0.1;
}
