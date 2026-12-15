import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_home_app/presentation/providers/audio_group_provider.dart';

import '../helpers/mock_repositories.dart';

void main() {
  group('Multi-Zone Audio Grouping Controller Unit Tests', () {
    late FakeMediaPlayerRepository repository;
    late MediaAudioNotifier notifier;

    setUp(() async {
      repository = FakeMediaPlayerRepository();
      notifier = MediaAudioNotifier(repository);
      await notifier.loadSpeakers();
    });

    test('Loads smart speakers across Living Room, Kitchen, and Patio with 0.0ms drift', () {
      final speakers = notifier.state.speakers;
      expect(speakers.length, equals(3));
      expect(
        speakers.map((s) => s.room).toSet(),
        containsAll(['Living Room', 'Kitchen', 'Patio']),
      );
      expect(notifier.state.groupedSpeakers.length, equals(2));
      expect(notifier.state.ungroupedSpeakers.length, equals(1));
      expect(notifier.state.maxDriftMs, equals(0.0));
    });

    test('Forms whole-home audio group across all 3 zones with clock leader and 0.0ms drift', () async {
      await notifier.formWholeHomeGroup();

      expect(notifier.state.groupedSpeakers.length, equals(3));
      expect(notifier.state.ungroupedSpeakers, isEmpty);
      expect(notifier.state.isGroupPlaying, isTrue);
      expect(notifier.state.maxDriftMs, equals(0.0));
      expect(
        notifier.state.speakers.where((s) => s.isGroupLeader).length,
        equals(1),
      );
      expect(
        repository.bridgeInvocations.any(
          (c) => c.startsWith('formAudioGroup:grp_whole_home:3'),
        ),
        isTrue,
      );
    });

    test('Adjusts master group volume uniformly across all grouped speakers with zero drift', () async {
      await notifier.formWholeHomeGroup();
      await notifier.setGroupMasterVolume(74);

      expect(notifier.state.groupMasterVolume, equals(74));
      for (final speaker in notifier.state.groupedSpeakers) {
        expect(speaker.volume, equals(74));
        expect(speaker.latencyDriftMs, equals(0.0));
      }
      for (final speaker in repository.speakers) {
        expect(speaker.volume, equals(74));
        expect(speaker.latencyDriftMs, equals(0.0));
      }
      expect(
        repository.bridgeInvocations.contains(
          'setGroupVolume:grp_whole_home:74',
        ),
        isTrue,
      );
    });

    test('Adjusts per-zone volume independently without altering other grouped zones', () async {
      await notifier.formWholeHomeGroup();
      await notifier.setGroupMasterVolume(50);

      await notifier.setZoneVolume('spk_patio_audio', 22);

      final living = notifier.state.speakers.firstWhere(
        (s) => s.id == 'spk_living_soundbar',
      );
      final kitchen = notifier.state.speakers.firstWhere(
        (s) => s.id == 'spk_kitchen_speaker',
      );
      final patio = notifier.state.speakers.firstWhere(
        (s) => s.id == 'spk_patio_audio',
      );

      expect(patio.volume, equals(22));
      expect(patio.isGrouped, isTrue);
      expect(patio.latencyDriftMs, equals(0.0));
      expect(living.volume, equals(50));
      expect(kitchen.volume, equals(50));
      expect(
        repository.bridgeInvocations.contains(
          'setZoneVolume:spk_patio_audio:22',
        ),
        isTrue,
      );
    });

    test('Toggles individual speaker group membership and reassigns clock leader cleanly', () async {
      // Patio starts ungrouped -> join group
      await notifier.toggleSpeakerInGroup('spk_patio_audio');
      expect(notifier.state.groupedSpeakers.length, equals(3));

      // Remove current group leader (Living Room Soundbar) -> Kitchen becomes leader
      await notifier.toggleSpeakerInGroup('spk_living_soundbar');
      expect(notifier.state.groupedSpeakers.length, equals(2));
      final living = notifier.state.speakers.firstWhere(
        (s) => s.id == 'spk_living_soundbar',
      );
      final kitchen = notifier.state.speakers.firstWhere(
        (s) => s.id == 'spk_kitchen_speaker',
      );
      expect(living.isGrouped, isFalse);
      expect(living.isGroupLeader, isFalse);
      expect(kitchen.isGroupLeader, isTrue);

      // Ungroup remaining zones
      await notifier.ungroupAll();
      expect(notifier.state.groupedSpeakers, isEmpty);
      expect(notifier.state.hasActiveGroup, isFalse);
    });

    test('Synchronizes playback across grouped zones and toggles per-zone mute independently', () async {
      await notifier.formWholeHomeGroup();
      expect(notifier.state.isGroupPlaying, isTrue);

      await notifier.toggleGroupPlayback();
      expect(notifier.state.isGroupPlaying, isFalse);
      for (final s in notifier.state.groupedSpeakers) {
        expect(s.isPlaying, isFalse);
      }

      await notifier.toggleZonePlayback('spk_kitchen_speaker');
      expect(notifier.state.isGroupPlaying, isTrue);
      for (final s in notifier.state.groupedSpeakers) {
        expect(s.isPlaying, isTrue);
      }

      await notifier.toggleZoneMute('spk_patio_audio');
      final patio = notifier.state.speakers.firstWhere(
        (s) => s.id == 'spk_patio_audio',
      );
      final kitchen = notifier.state.speakers.firstWhere(
        (s) => s.id == 'spk_kitchen_speaker',
      );
      expect(patio.isMuted, isTrue);
      expect(kitchen.isMuted, isFalse);
    });

    test('Registers newly commissioned Matter Cast speaker and updates track metadata', () async {
      await notifier.registerCommissionedSpeaker(
        id: 'spk_office_mini',
        name: 'Office Monitor Audio',
        room: 'Home Office',
        protocol: 'Matter Cast 1.3',
      );

      expect(notifier.state.speakers.length, equals(4));

      await notifier.selectTrack(
        trackTitle: 'Solar Studio Focus',
        artistName: 'Minimal Architecture Audio',
      );

      for (final s in notifier.state.speakers) {
        expect(s.trackTitle, equals('Solar Studio Focus'));
        expect(s.latencyDriftMs, equals(0.0));
      }
    });
  });
}
