import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_home_app/core/di/injection.dart';
import 'package:nexus_home_app/core/theme/app_theme.dart';
import 'package:nexus_home_app/data/models/device_model.dart';
import 'package:nexus_home_app/data/repositories/automation_repository.dart';
import 'package:nexus_home_app/data/repositories/device_repository.dart';
import 'package:nexus_home_app/data/repositories/emergency_repository.dart';
import 'package:nexus_home_app/data/repositories/media_player_repository.dart';
import 'package:nexus_home_app/data/repositories/mesh_repository.dart';
import 'package:nexus_home_app/presentation/audio/multi_zone_audio_sheet.dart';
import 'package:nexus_home_app/presentation/dashboard/dashboard_view.dart';
import 'package:nexus_home_app/presentation/dashboard/widgets/device_control_sheet.dart';
import 'package:nexus_home_app/presentation/providers/audio_group_provider.dart';
import 'package:nexus_home_app/presentation/providers/device_provider.dart';

import '../helpers/mock_repositories.dart';

void main() {
  late FakeDeviceRepository deviceRepo;
  late FakeMediaPlayerRepository mediaRepo;

  setUp(() {
    getIt.reset();
    deviceRepo = FakeDeviceRepository();
    mediaRepo = FakeMediaPlayerRepository();
    getIt.registerSingleton<DeviceRepository>(deviceRepo);
    getIt.registerSingleton<MeshRepository>(FakeMeshRepository());
    getIt.registerSingleton<AutomationRepository>(FakeAutomationRepository());
    getIt.registerSingleton<EmergencyRepository>(FakeEmergencyRepository());
    getIt.registerSingleton<MediaPlayerRepository>(mediaRepo);
    setupDependencyInjection();
  });

  testWidgets(
    'MultiZoneAudioSheet renders speaker zones, group toggles, and master volume slider',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaPlayerRepositoryProvider.overrideWithValue(mediaRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: MultiZoneAudioSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Multi-Zone Audio Controller'), findsOneWidget);
      expect(find.text('Uniform Group Master Volume'), findsOneWidget);
      expect(find.text('Living Room Acoustic Bar'), findsOneWidget);
      expect(find.text('Kitchen Culinary Speaker'), findsOneWidget);
      expect(find.text('Patio Weatherproof Audio'), findsOneWidget);
      expect(
        find.byKey(const Key('slider_group_master_volume')),
        findsOneWidget,
      );

      // Tap "Group All Zones" button
      await tester.tap(find.text('Group All Zones'));
      await tester.pumpAndSettle();

      expect(find.text('3 Synced'), findsOneWidget);
      expect(
        mediaRepo.speakers.every((s) => s.isGrouped && s.latencyDriftMs == 0.0),
        isTrue,
      );

      // Wait for floating SnackBar to dismiss before dragging lower zone sliders
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // Drag Uniform Group Master Volume slider to adjust all grouped zones
      final masterSlider = find.byKey(const Key('slider_group_master_volume'));
      await tester.ensureVisible(masterSlider);
      await tester.drag(masterSlider, const Offset(100, 0));
      await tester.pumpAndSettle();
      final uniformVol = mediaRepo.speakers.first.volume;
      expect(
        mediaRepo.speakers.every(
          (s) => s.volume == uniformVol && s.latencyDriftMs == 0.0,
        ),
        isTrue,
      );

      // Drag Patio per-zone volume slider independently
      final patioSlider = find.byKey(
        const Key('slider_zone_volume_spk_patio_audio'),
      );
      await tester.ensureVisible(patioSlider);
      await tester.pumpAndSettle();
      await tester.drag(patioSlider, const Offset(-120, 0));
      await tester.pumpAndSettle();
      final patioSpeaker = mediaRepo.speakers.firstWhere(
        (s) => s.id == 'spk_patio_audio',
      );
      final livingSpeaker = mediaRepo.speakers.firstWhere(
        (s) => s.id == 'spk_living_soundbar',
      );
      expect(patioSpeaker.volume, lessThan(livingSpeaker.volume));
      expect(patioSpeaker.latencyDriftMs, equals(0.0));

      // Tap "Ungroup All" button
      final ungroupBtn = find.text('Ungroup All');
      await tester.ensureVisible(ungroupBtn);
      await tester.tap(ungroupBtn);
      await tester.pumpAndSettle();

      expect(find.text('Standalone'), findsOneWidget);
      expect(mediaRepo.speakers.every((s) => !s.isGrouped), isTrue);
    },
  );

  testWidgets(
    'MultiZoneAudioSheet & DashboardView AudioSyncStrip render without overflow on 800x360 landscape',
    (tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deviceListProvider.overrideWith(
              (ref) => DeviceListNotifier(deviceRepo),
            ),
            mediaPlayerRepositoryProvider.overrideWithValue(mediaRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: MultiZoneAudioSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deviceListProvider.overrideWith(
              (ref) => DeviceListNotifier(deviceRepo),
            ),
            mediaPlayerRepositoryProvider.overrideWithValue(mediaRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(body: DashboardView()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Whole-Home Audio'), findsOneWidget);
    },
  );

  testWidgets(
    'Speaker DeviceControlSheet renders Zone Volume slider and Whole-Home Group switch',
    (tester) async {
      final speakerDevice = DeviceModel(
        id: 'spk_living_soundbar',
        name: 'Living Room Acoustic Bar',
        room: 'Living Room',
        type: 'speaker',
        protocol: 'Matter Cast 1.3',
        isPowered: true,
        position: 48,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deviceListProvider.overrideWith(
              (ref) => DeviceListNotifier(deviceRepo),
            ),
            mediaPlayerRepositoryProvider.overrideWithValue(mediaRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(body: DeviceControlSheet(device: speakerDevice)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Zone Volume'), findsOneWidget);
      expect(find.text('Include in Whole-Home Group'), findsOneWidget);
      expect(find.text('Open Multi-Zone Audio Controller'), findsOneWidget);
    },
  );
}
