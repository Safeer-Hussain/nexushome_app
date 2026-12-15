import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/injection.dart';
import '../../data/models/media_player_model.dart';
import '../../data/repositories/media_player_repository.dart';
import '../../domain/entities/media_player_entity.dart';

class MediaAudioState {
  final List<MediaPlayerEntity> speakers;
  final double clockDriftMs;
  final String activeTrackTitle;
  final String activeArtistName;
  final bool isSyncing;

  const MediaAudioState({
    this.speakers = const [],
    this.clockDriftMs = 0.0,
    this.activeTrackTitle = 'Glass Pavilion (Spatial Mix)',
    this.activeArtistName = 'Nexus Ambient Ensemble',
    this.isSyncing = false,
  });

  List<MediaPlayerEntity> get groupedSpeakers =>
      speakers.where((s) => s.isGrouped).toList();

  List<MediaPlayerEntity> get ungroupedSpeakers =>
      speakers.where((s) => !s.isGrouped).toList();

  bool get hasActiveGroup => groupedSpeakers.isNotEmpty;

  bool get isGroupPlaying => groupedSpeakers.any((s) => s.isPlaying);

  String get activeGroupName {
    final grouped = groupedSpeakers;
    if (grouped.isEmpty) return 'Standalone Zones';
    return grouped.first.groupName ?? 'Whole-Home Sync';
  }

  int get groupMasterVolume {
    final target = groupedSpeakers.isNotEmpty ? groupedSpeakers : speakers;
    if (target.isEmpty) return 45;
    final total = target.fold<int>(0, (sum, item) => sum + item.volume);
    return (total / target.length).round().clamp(0, 100);
  }

  double get maxDriftMs {
    final grouped = groupedSpeakers;
    if (grouped.isEmpty) return 0.0;
    return grouped.fold<double>(
      0.0,
      (maxVal, s) => s.latencyDriftMs > maxVal ? s.latencyDriftMs : maxVal,
    );
  }

  AudioGroupSummary? get wholeHomeGroupSummary {
    final grouped = groupedSpeakers;
    if (grouped.isEmpty) return null;
    return AudioGroupSummary(
      groupId: grouped.first.groupId ?? 'grp_whole_home',
      groupName: activeGroupName,
      members: grouped,
      masterVolume: groupMasterVolume,
      isPlaying: isGroupPlaying,
      maxDriftMs: maxDriftMs,
    );
  }

  MediaAudioState copyWith({
    List<MediaPlayerEntity>? speakers,
    double? clockDriftMs,
    String? activeTrackTitle,
    String? activeArtistName,
    bool? isSyncing,
  }) {
    return MediaAudioState(
      speakers: speakers ?? this.speakers,
      clockDriftMs: clockDriftMs ?? this.clockDriftMs,
      activeTrackTitle: activeTrackTitle ?? this.activeTrackTitle,
      activeArtistName: activeArtistName ?? this.activeArtistName,
      isSyncing: isSyncing ?? this.isSyncing,
    );
  }
}

final mediaPlayerRepositoryProvider = Provider<MediaPlayerRepository>((ref) {
  return getIt<MediaPlayerRepository>();
});

final mediaAudioProvider =
    StateNotifierProvider<MediaAudioNotifier, MediaAudioState>((ref) {
      final repo = ref.watch(mediaPlayerRepositoryProvider);
      return MediaAudioNotifier(repo);
    });

class MediaAudioNotifier extends StateNotifier<MediaAudioState> {
  final MediaPlayerRepository _repository;

  static const String defaultGroupId = 'grp_whole_home';
  static const String defaultGroupName = 'Whole-Home Sync';

  MediaAudioNotifier(this._repository) : super(const MediaAudioState()) {
    loadSpeakers();
  }

  Future<void> loadSpeakers() async {
    try {
      final list = await _repository.getAllSpeakers();
      final playing = list.where((s) => s.isPlaying).toList();
      final refSpeaker = playing.isNotEmpty
          ? playing.first
          : (list.isNotEmpty ? list.first : null);
      state = state.copyWith(
        speakers: list,
        clockDriftMs: 0.0,
        activeTrackTitle:
            refSpeaker?.trackTitle ?? 'Glass Pavilion (Spatial Mix)',
        activeArtistName: refSpeaker?.artistName ?? 'Nexus Ambient Ensemble',
      );
    } catch (_) {
      // Defensive guard for isolated headless widget environments
    }
  }

  /// Forms a whole-home synchronized audio group across Living Room, Kitchen, Patio, etc.
  Future<void> formWholeHomeGroup({
    List<String>? speakerIds,
    String groupName = defaultGroupName,
  }) async {
    final targetIds =
        speakerIds ?? state.speakers.map((s) => s.id).toList(growable: false);
    if (targetIds.isEmpty) return;

    final leaderId = targetIds.first;
    final now = DateTime.now().millisecondsSinceEpoch;

    state = state.copyWith(
      clockDriftMs: 0.0,
      speakers: [
        for (final s in state.speakers)
          if (targetIds.contains(s.id))
            s.copyWith(
              groupId: defaultGroupId,
              groupName: groupName,
              isGroupLeader: s.id == leaderId,
              isPowered: true,
              isPlaying: true,
              trackTitle: state.activeTrackTitle,
              artistName: state.activeArtistName,
              latencyDriftMs: 0.0,
              updatedAt: now,
            )
          else
            s,
      ],
    );

    await _repository.formAudioGroup(
      groupId: defaultGroupId,
      groupName: groupName,
      speakerIds: targetIds,
      trackTitle: state.activeTrackTitle,
      artistName: state.activeArtistName,
    );
  }

  /// Ungroups all speakers into independent per-room audio zones
  Future<void> ungroupAll() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    state = state.copyWith(
      clockDriftMs: 0.0,
      speakers: [
        for (final s in state.speakers)
          s.copyWith(clearGroup: true, latencyDriftMs: 0.0, updatedAt: now),
      ],
    );

    await _repository.ungroupAll(defaultGroupId);
  }

  /// Adds or removes an individual speaker from the synchronized audio group
  Future<void> toggleSpeakerInGroup(String speakerId) async {
    final idx = state.speakers.indexWhere((s) => s.id == speakerId);
    if (idx == -1) return;

    final target = state.speakers[idx];
    final willJoin = !target.isGrouped;
    final now = DateTime.now().millisecondsSinceEpoch;

    final currentGroupIds = state.groupedSpeakers.map((s) => s.id).toList();
    final updatedGroupIds = List<String>.from(currentGroupIds);
    if (willJoin && !updatedGroupIds.contains(speakerId)) {
      updatedGroupIds.add(speakerId);
    } else if (!willJoin) {
      updatedGroupIds.remove(speakerId);
    }

    final leaderId = updatedGroupIds.isNotEmpty ? updatedGroupIds.first : null;
    final groupIsPlaying = state.groupedSpeakers.any((s) => s.isPlaying);
    final effectivePlaying = willJoin
        ? (groupIsPlaying || updatedGroupIds.length == 1)
        : false;

    state = state.copyWith(
      clockDriftMs: 0.0,
      speakers: [
        for (final s in state.speakers)
          if (s.id == speakerId)
            willJoin
                ? s.copyWith(
                    groupId: defaultGroupId,
                    groupName: defaultGroupName,
                    isGroupLeader: s.id == leaderId,
                    isPowered: true,
                    isPlaying: effectivePlaying,
                    trackTitle: state.activeTrackTitle,
                    artistName: state.activeArtistName,
                    latencyDriftMs: 0.0,
                    updatedAt: now,
                  )
                : s.copyWith(
                    clearGroup: true,
                    isPlaying: false,
                    latencyDriftMs: 0.0,
                    updatedAt: now,
                  )
          else if (s.isGrouped)
            s.copyWith(
              isGroupLeader: s.id == leaderId,
              latencyDriftMs: 0.0,
              updatedAt: now,
            )
          else
            s,
      ],
    );

    await _repository.toggleSpeakerGroupMembership(
      speakerId: speakerId,
      join: willJoin,
      groupId: defaultGroupId,
      groupName: defaultGroupName,
      updatedGroupMemberIds: updatedGroupIds,
      groupIsPlaying: effectivePlaying,
      trackTitle: state.activeTrackTitle,
      artistName: state.activeArtistName,
    );
  }

  /// Uniformly adjusts volume across all grouped speakers with zero latency drift
  Future<void> setGroupMasterVolume(int targetVolume) async {
    final groupedIds = state.groupedSpeakers.map((s) => s.id).toList();
    if (groupedIds.isEmpty) return;

    final clamped = targetVolume.clamp(0, 100);
    final now = DateTime.now().millisecondsSinceEpoch;

    state = state.copyWith(
      clockDriftMs: 0.0,
      speakers: [
        for (final s in state.speakers)
          if (groupedIds.contains(s.id))
            s.copyWith(
              volume: clamped,
              isMuted: clamped == 0,
              latencyDriftMs: 0.0,
              updatedAt: now,
            )
          else
            s,
      ],
    );

    await _repository.setGroupVolume(
      groupId: defaultGroupId,
      speakerIds: groupedIds,
      volume: clamped,
    );
  }

  /// Independently adjusts a single zone speaker volume without altering other zones
  Future<void> setZoneVolume(String speakerId, int volume) async {
    final idx = state.speakers.indexWhere((s) => s.id == speakerId);
    if (idx == -1) return;

    final clamped = volume.clamp(0, 100);
    final now = DateTime.now().millisecondsSinceEpoch;

    state = state.copyWith(
      speakers: [
        for (final s in state.speakers)
          if (s.id == speakerId)
            s.copyWith(
              volume: clamped,
              isMuted: clamped == 0,
              latencyDriftMs: 0.0,
              updatedAt: now,
            )
          else
            s,
      ],
    );

    await _repository.setZoneVolume(speakerId, clamped);
  }

  /// Toggles play/pause uniformly for the active audio group
  Future<void> toggleGroupPlayback() async {
    final grouped = state.groupedSpeakers;
    if (grouped.isEmpty) return;

    final nextPlaying = !state.isGroupPlaying;
    final ids = grouped.map((s) => s.id).toList();
    final now = DateTime.now().millisecondsSinceEpoch;

    state = state.copyWith(
      clockDriftMs: 0.0,
      speakers: [
        for (final s in state.speakers)
          if (ids.contains(s.id))
            s.copyWith(
              isPowered: true,
              isPlaying: nextPlaying,
              latencyDriftMs: 0.0,
              updatedAt: now,
            )
          else
            s,
      ],
    );

    await _repository.togglePlayback(
      targetId: defaultGroupId,
      isPlaying: nextPlaying,
      isGroup: true,
      speakerIds: ids,
    );
  }

  /// Toggles playback for a zone (synchronizing the group if the speaker is grouped)
  Future<void> toggleZonePlayback(String speakerId) async {
    final idx = state.speakers.indexWhere((s) => s.id == speakerId);
    if (idx == -1) return;

    final target = state.speakers[idx];
    if (target.isGrouped) {
      await toggleGroupPlayback();
      return;
    }

    final nextPlaying = !target.isPlaying;
    final now = DateTime.now().millisecondsSinceEpoch;

    state = state.copyWith(
      speakers: [
        for (final s in state.speakers)
          if (s.id == speakerId)
            s.copyWith(
              isPowered: true,
              isPlaying: nextPlaying,
              latencyDriftMs: 0.0,
              updatedAt: now,
            )
          else
            s,
      ],
    );

    await _repository.togglePlayback(
      targetId: speakerId,
      isPlaying: nextPlaying,
      isGroup: false,
      speakerIds: [speakerId],
    );
  }

  Future<void> toggleZoneMute(String speakerId) async {
    final idx = state.speakers.indexWhere((s) => s.id == speakerId);
    if (idx == -1) return;

    final nextMuted = !state.speakers[idx].isMuted;
    final now = DateTime.now().millisecondsSinceEpoch;

    state = state.copyWith(
      speakers: [
        for (final s in state.speakers)
          if (s.id == speakerId)
            s.copyWith(isMuted: nextMuted, updatedAt: now)
          else
            s,
      ],
    );

    await _repository.toggleMute(speakerId, nextMuted);
  }

  Future<void> selectTrack({
    required String trackTitle,
    required String artistName,
  }) async {
    final allIds = state.speakers.map((s) => s.id).toList();
    final now = DateTime.now().millisecondsSinceEpoch;

    state = state.copyWith(
      activeTrackTitle: trackTitle,
      activeArtistName: artistName,
      clockDriftMs: 0.0,
      speakers: [
        for (final s in state.speakers)
          s.copyWith(
            trackTitle: trackTitle,
            artistName: artistName,
            latencyDriftMs: 0.0,
            updatedAt: now,
          ),
      ],
    );

    await _repository.updateTrack(
      speakerIds: allIds,
      trackTitle: trackTitle,
      artistName: artistName,
    );
  }

  Future<void> registerCommissionedSpeaker({
    required String id,
    required String name,
    required String room,
    required String protocol,
  }) async {
    final speaker = MediaPlayerModel(
      id: id,
      name: name,
      room: room,
      protocol: protocol,
      isPowered: true,
      isPlaying: false,
      isMuted: false,
      volume: 45,
      trackTitle: state.activeTrackTitle,
      artistName: state.activeArtistName,
      latencyDriftMs: 0.0,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );

    state = state.copyWith(speakers: [...state.speakers, speaker]);
    await _repository.registerSpeaker(speaker);
  }
}
