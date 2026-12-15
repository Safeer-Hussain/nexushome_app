import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../../core/platform/matter_native_bridge.dart';
import '../models/media_player_model.dart';

class MediaPlayerRepository {
  final AppDatabase appDatabase;
  final MatterNativeBridge matterBridge;

  MediaPlayerRepository({
    required this.appDatabase,
    required this.matterBridge,
  });

  Future<List<MediaPlayerModel>> getAllSpeakers() async {
    final db = await appDatabase.database;
    final maps = await db.query(
      'media_players',
      orderBy: 'is_group_leader DESC, room ASC, name ASC',
    );
    return maps.map((m) => MediaPlayerModel.fromMap(m)).toList();
  }

  Future<void> registerSpeaker(MediaPlayerModel speaker) async {
    final db = await appDatabase.database;
    await db.insert(
      'media_players',
      speaker.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> setZoneVolume(String speakerId, int volume) async {
    final db = await appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final clamped = volume.clamp(0, 100);

    await db.update(
      'media_players',
      {
        'volume': clamped,
        'is_muted': clamped == 0 ? 1 : 0,
        'latency_drift_ms': 0.0,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [speakerId],
    );

    await db.update(
      'devices',
      {'position': clamped, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [speakerId],
    );

    await matterBridge.setZoneVolume(speakerId: speakerId, volume: clamped);
  }

  Future<void> setGroupVolume({
    required String groupId,
    required List<String> speakerIds,
    required int volume,
  }) async {
    if (speakerIds.isEmpty) return;
    final db = await appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final clamped = volume.clamp(0, 100);
    final placeholders = List.filled(speakerIds.length, '?').join(',');

    await db.update(
      'media_players',
      {
        'volume': clamped,
        'is_muted': clamped == 0 ? 1 : 0,
        'latency_drift_ms': 0.0,
        'updated_at': now,
      },
      where: 'id IN ($placeholders)',
      whereArgs: speakerIds,
    );

    await db.update(
      'devices',
      {'position': clamped, 'updated_at': now},
      where: 'id IN ($placeholders)',
      whereArgs: speakerIds,
    );

    await matterBridge.setGroupVolume(
      groupId: groupId,
      speakerIds: speakerIds,
      volume: clamped,
    );
  }

  Future<void> formAudioGroup({
    required String groupId,
    required String groupName,
    required List<String> speakerIds,
    required String trackTitle,
    required String artistName,
    bool startPlayback = true,
  }) async {
    if (speakerIds.isEmpty) return;
    final db = await appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final leaderId = speakerIds.first;

    for (final id in speakerIds) {
      await db.update(
        'media_players',
        {
          'group_id': groupId,
          'group_name': groupName,
          'is_group_leader': id == leaderId ? 1 : 0,
          'is_powered': 1,
          'is_playing': startPlayback ? 1 : 0,
          'track_title': trackTitle,
          'artist_name': artistName,
          'latency_drift_ms': 0.0,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }

    await matterBridge.groupAudioZones(
      groupId: groupId,
      groupName: groupName,
      speakerIds: speakerIds,
      leaderId: leaderId,
    );
  }

  Future<void> toggleSpeakerGroupMembership({
    required String speakerId,
    required bool join,
    String groupId = 'grp_whole_home',
    String groupName = 'Whole-Home Sync',
    required List<String> updatedGroupMemberIds,
    bool groupIsPlaying = true,
    String trackTitle = 'Glass Pavilion (Spatial Mix)',
    String artistName = 'Nexus Ambient Ensemble',
  }) async {
    final db = await appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;

    if (join) {
      final isLeader =
          updatedGroupMemberIds.length == 1 &&
          updatedGroupMemberIds.first == speakerId;
      await db.update(
        'media_players',
        {
          'group_id': groupId,
          'group_name': groupName,
          'is_group_leader': isLeader ? 1 : 0,
          'is_powered': 1,
          'is_playing': groupIsPlaying ? 1 : 0,
          'track_title': trackTitle,
          'artist_name': artistName,
          'latency_drift_ms': 0.0,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [speakerId],
      );

      final leaderId = updatedGroupMemberIds.isNotEmpty
          ? updatedGroupMemberIds.first
          : speakerId;
      await matterBridge.groupAudioZones(
        groupId: groupId,
        groupName: groupName,
        speakerIds: updatedGroupMemberIds,
        leaderId: leaderId,
      );
    } else {
      await db.update(
        'media_players',
        {
          'group_id': null,
          'group_name': null,
          'is_group_leader': 0,
          'is_playing': 0,
          'latency_drift_ms': 0.0,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [speakerId],
      );

      if (updatedGroupMemberIds.isNotEmpty) {
        await db.update(
          'media_players',
          {'is_group_leader': 1, 'updated_at': now},
          where: 'id = ?',
          whereArgs: [updatedGroupMemberIds.first],
        );
      }

      await matterBridge.ungroupAudioZone(
        speakerId: speakerId,
        groupId: groupId,
      );
    }
  }

  Future<void> ungroupAll(String groupId) async {
    final db = await appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final rows = await db.query(
      'media_players',
      columns: ['id'],
      where: 'group_id = ?',
      whereArgs: [groupId],
    );

    await db.update(
      'media_players',
      {
        'group_id': null,
        'group_name': null,
        'is_group_leader': 0,
        'latency_drift_ms': 0.0,
        'updated_at': now,
      },
      where: 'group_id = ?',
      whereArgs: [groupId],
    );

    for (final row in rows) {
      await matterBridge.ungroupAudioZone(
        speakerId: row['id'] as String,
        groupId: groupId,
      );
    }
  }

  Future<void> togglePlayback({
    required String targetId,
    required bool isPlaying,
    required bool isGroup,
    required List<String> speakerIds,
  }) async {
    if (speakerIds.isEmpty) return;
    final db = await appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final placeholders = List.filled(speakerIds.length, '?').join(',');

    await db.update(
      'media_players',
      {
        'is_powered': 1,
        'is_playing': isPlaying ? 1 : 0,
        'latency_drift_ms': 0.0,
        'updated_at': now,
      },
      where: 'id IN ($placeholders)',
      whereArgs: speakerIds,
    );

    await matterBridge.toggleAudioPlayback(
      targetId: targetId,
      isPlaying: isPlaying,
      isGroup: isGroup,
      speakerIds: speakerIds,
    );
  }

  Future<void> toggleMute(String speakerId, bool isMuted) async {
    final db = await appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.update(
      'media_players',
      {'is_muted': isMuted ? 1 : 0, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [speakerId],
    );
  }

  Future<void> updateTrack({
    required List<String> speakerIds,
    required String trackTitle,
    required String artistName,
  }) async {
    if (speakerIds.isEmpty) return;
    final db = await appDatabase.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final placeholders = List.filled(speakerIds.length, '?').join(',');

    await db.update(
      'media_players',
      {
        'track_title': trackTitle,
        'artist_name': artistName,
        'latency_drift_ms': 0.0,
        'updated_at': now,
      },
      where: 'id IN ($placeholders)',
      whereArgs: speakerIds,
    );
  }
}
