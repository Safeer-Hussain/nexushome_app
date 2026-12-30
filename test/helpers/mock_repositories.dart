import 'dart:async';
import 'dart:math';

import 'package:nexus_home_app/core/database/app_database.dart';
import 'package:nexus_home_app/core/platform/matter_native_bridge.dart';
import 'package:nexus_home_app/data/models/automation_rule_model.dart';
import 'package:nexus_home_app/data/models/billing_tariff_model.dart';
import 'package:nexus_home_app/data/models/device_model.dart';
import 'package:nexus_home_app/data/models/energy_telemetry_model.dart';
import 'package:nexus_home_app/data/models/mesh_node_model.dart';
import 'package:nexus_home_app/data/models/media_player_model.dart';
import 'package:nexus_home_app/data/models/scene_model.dart';
import 'package:nexus_home_app/data/models/emergency_event_model.dart';
import 'package:nexus_home_app/data/repositories/automation_repository.dart';
import 'package:nexus_home_app/data/repositories/device_repository.dart';
import 'package:nexus_home_app/data/repositories/energy_repository.dart';
import 'package:nexus_home_app/data/repositories/mesh_repository.dart';
import 'package:nexus_home_app/data/repositories/emergency_repository.dart';
import 'package:nexus_home_app/data/repositories/media_player_repository.dart';

class FakeDeviceRepository implements DeviceRepository {
  List<DeviceModel> devices = [];

  FakeDeviceRepository([List<DeviceModel>? initial]) {
    devices = initial != null ? List.from(initial) : _createSampleDevices();
  }

  @override
  AppDatabase get appDatabase => throw UnimplementedError();

  @override
  MatterNativeBridge get matterBridge => throw UnimplementedError();

  static List<DeviceModel> _createSampleDevices() {
    final now = DateTime.now().millisecondsSinceEpoch;
    return [
      DeviceModel(
        id: 'dev_living_ambient_light',
        name: 'Living Room Ambient Light',
        room: 'Living Room',
        type: 'light',
        protocol: 'Thread 1.3',
        isPowered: true,
        brightness: 85,
        colorTemp: 3200,
        targetTemp: 22.0,
        currentTemp: 22.4,
        hvacMode: 'cool',
        isLocked: true,
        position: 0,
        powerWatts: 24.5,
        rssi: -48,
        pairingCode: '8234-9120-441',
        updatedAt: now,
      ),
      DeviceModel(
        id: 'dev_living_hvac',
        name: 'Living Climate Controller',
        room: 'Living Room',
        type: 'hvac',
        protocol: 'Matter over Wi-Fi',
        isPowered: true,
        brightness: 0,
        colorTemp: 0,
        targetTemp: 21.5,
        currentTemp: 22.8,
        hvacMode: 'cool',
        isLocked: true,
        position: 0,
        powerWatts: 840.0,
        rssi: -52,
        pairingCode: '4510-8821-903',
        updatedAt: now,
      ),
      DeviceModel(
        id: 'dev_main_entrance_lock',
        name: 'Front Portal Deadbolt',
        room: 'Living Room',
        type: 'lock',
        protocol: 'Thread 1.3',
        isPowered: true,
        brightness: 0,
        colorTemp: 0,
        targetTemp: 22.0,
        currentTemp: 22.0,
        hvacMode: 'off',
        isLocked: true,
        position: 0,
        powerWatts: 4.2,
        rssi: -44,
        pairingCode: '1940-5562-110',
        updatedAt: now,
      ),
    ];
  }

  @override
  Future<List<DeviceModel>> getAllDevices() async => List.from(devices);

  @override
  Future<List<DeviceModel>> getDevicesByRoom(String room) async =>
      devices.where((d) => d.room == room).toList();

  @override
  Future<void> togglePower(String id, bool isPowered) async {
    final idx = devices.indexWhere((d) => d.id == id);
    if (idx != -1) {
      devices[idx] = DeviceModel.fromEntity(
        devices[idx].copyWith(isPowered: isPowered),
      );
    }
  }

  @override
  Future<void> updateAttributes(
    String id, {
    int? brightness,
    int? colorTemp,
    double? targetTemp,
    String? hvacMode,
    bool? isLocked,
    int? position,
    int? chargeCurrentAmps,
    double? chargeSocPercent,
    bool? offPeakScheduleEnabled,
    double? powerWatts,
    bool? circadianModeEnabled,
  }) async {
    final idx = devices.indexWhere((d) => d.id == id);
    if (idx != -1) {
      devices[idx] = DeviceModel.fromEntity(
        devices[idx].copyWith(
          brightness: brightness,
          colorTemp: colorTemp,
          targetTemp: targetTemp,
          hvacMode: hvacMode,
          isLocked: isLocked,
          position: position,
          chargeCurrentAmps: chargeCurrentAmps,
          chargeSocPercent: chargeSocPercent,
          offPeakScheduleEnabled: offPeakScheduleEnabled,
          powerWatts: powerWatts,
          circadianModeEnabled: circadianModeEnabled,
        ),
      );
    }
  }

  @override
  Future<void> batchUpdateColorTemp({
    required List<String> deviceIds,
    required int colorTemp,
    int? brightness,
  }) async {
    for (int i = 0; i < devices.length; i++) {
      if (deviceIds.contains(devices[i].id)) {
        devices[i] = DeviceModel.fromEntity(
          devices[i].copyWith(
            colorTemp: colorTemp,
            brightness: brightness ?? devices[i].brightness,
          ),
        );
      }
    }
  }

  @override
  Future<void> commissionDevice(DeviceModel device) async {
    devices.add(device);
  }

  @override
  Future<void> deleteDevice(String id) async {
    devices.removeWhere((d) => d.id == id);
  }
}

class FakeMeshRepository implements MeshRepository {
  List<MeshNodeModel> nodes = [];

  FakeMeshRepository() {
    final now = DateTime.now().millisecondsSinceEpoch;
    nodes = [
      MeshNodeModel(
        id: 'node_border_router',
        deviceId: 'dev_border_hub',
        nodeName: 'Nexus Border Router 01',
        nodeType: 'border_router',
        protocol: 'Thread 1.3',
        rssi: -32,
        hopCount: 0,
        status: 'active',
        xPos: 0.5,
        yPos: 0.5,
        updatedAt: now,
      ),
      MeshNodeModel(
        id: 'node_router_living',
        deviceId: 'dev_living_ambient_light',
        nodeName: 'Living Router Node',
        nodeType: 'router',
        protocol: 'Thread 1.3',
        rssi: -48,
        hopCount: 1,
        status: 'active',
        xPos: 0.3,
        yPos: 0.3,
        updatedAt: now,
      ),
    ];
  }

  @override
  AppDatabase get appDatabase => throw UnimplementedError();

  @override
  MatterNativeBridge get matterBridge => throw UnimplementedError();

  @override
  Future<List<MeshNodeModel>> getAllNodes() async => List.from(nodes);

  @override
  Future<void> addNode(MeshNodeModel node) async {
    nodes.add(node);
  }

  @override
  Future<Map<String, dynamic>> runMeshDiagnostics() async {
    return {
      'status': 'HEALTHY',
      'activeThreadRouters': 4,
      'averageHopLatencyMs': 14.2,
      'borderRouterReachability': '99.98%',
    };
  }
}

class FakeAutomationRepository implements AutomationRepository {
  List<SceneModel> scenes = [];
  List<AutomationRuleModel> rules = [];

  FakeAutomationRepository() {
    final now = DateTime.now().millisecondsSinceEpoch;
    scenes = [
      const SceneModel(
        id: 'scene_good_morning',
        title: 'Good Morning',
        description: 'Warm lighting, disarm indoor sensors',
        iconName: 'wb_sunny_rounded',
        deviceActionsJson: '[]',
      ),
      const SceneModel(
        id: 'scene_away_armed',
        title: 'Away & Armed',
        description: 'Power off lights, lock perimeter',
        iconName: 'shield_rounded',
        deviceActionsJson: '[]',
      ),
    ];
    rules = [
      AutomationRuleModel(
        id: 'rule_01',
        title: 'Nightfall Perimeter Lockdown',
        triggerType: 'Time 23:00',
        triggerValue: '23:00',
        actionType: 'Secure smart deadbolts',
        actionTarget: 'All Zones',
        isEnabled: true,
        createdAt: now,
      ),
    ];
  }

  @override
  AppDatabase get appDatabase => throw UnimplementedError();

  @override
  MatterNativeBridge get matterBridge => throw UnimplementedError();

  @override
  Future<List<SceneModel>> getAllScenes() async => List.from(scenes);

  @override
  Future<List<AutomationRuleModel>> getAllRules() async => List.from(rules);

  @override
  Future<void> executeScene(SceneModel scene) async {}

  @override
  Future<void> toggleRule(String id, bool isEnabled) async {
    final idx = rules.indexWhere((r) => r.id == id);
    if (idx != -1) {
      rules[idx] = AutomationRuleModel.fromEntity(
        rules[idx].copyWith(isEnabled: isEnabled),
      );
    }
  }

  @override
  Future<void> createRule(AutomationRuleModel rule) async {
    rules.insert(0, rule);
  }

  @override
  Future<void> deleteRule(String id) async {
    rules.removeWhere((r) => r.id == id);
  }
}

class FakeEmergencyRepository implements EmergencyRepository {
  List<EmergencyEventModel> events = [];

  FakeEmergencyRepository([List<EmergencyEventModel>? initial]) {
    events = initial != null ? List.from(initial) : [];
  }

  @override
  AppDatabase get appDatabase => throw UnimplementedError();

  @override
  MatterNativeBridge get matterBridge => throw UnimplementedError();

  @override
  Future<List<EmergencyEventModel>> getActiveEmergencies() async =>
      events.where((e) => !e.isResolved).toList();

  @override
  Future<List<EmergencyEventModel>> getAllEmergencyHistory() async =>
      List.from(events);

  @override
  Future<void> recordEmergency(EmergencyEventModel event) async {
    events.insert(0, event);
  }

  @override
  Future<void> resolveEmergency(String id) async {
    final idx = events.indexWhere((e) => e.id == id);
    if (idx != -1) {
      events[idx] = EmergencyEventModel.fromEntity(
        events[idx].copyWith(isResolved: true),
      );
    }
  }

  @override
  Future<void> resolveAllEmergencies() async {
    for (int i = 0; i < events.length; i++) {
      events[i] = EmergencyEventModel.fromEntity(
        events[i].copyWith(isResolved: true),
      );
    }
  }
}

class FakeMediaPlayerRepository implements MediaPlayerRepository {
  List<MediaPlayerModel> speakers = [];
  final List<String> bridgeInvocations = [];

  FakeMediaPlayerRepository([List<MediaPlayerModel>? initial]) {
    speakers = initial != null ? List.from(initial) : _createSampleSpeakers();
  }

  static List<MediaPlayerModel> _createSampleSpeakers() {
    final now = DateTime.now().millisecondsSinceEpoch;
    return [
      MediaPlayerModel(
        id: 'spk_living_soundbar',
        name: 'Living Room Acoustic Bar',
        room: 'Living Room',
        protocol: 'Matter Cast 1.3',
        isPowered: true,
        isPlaying: true,
        isMuted: false,
        volume: 48,
        groupId: 'grp_whole_home',
        groupName: 'Whole-Home Sync',
        isGroupLeader: true,
        trackTitle: 'Glass Pavilion (Spatial Mix)',
        artistName: 'Nexus Ambient Ensemble',
        latencyDriftMs: 0.0,
        updatedAt: now,
      ),
      MediaPlayerModel(
        id: 'spk_kitchen_speaker',
        name: 'Kitchen Culinary Speaker',
        room: 'Kitchen',
        protocol: 'Matter Cast 1.3',
        isPowered: true,
        isPlaying: true,
        isMuted: false,
        volume: 48,
        groupId: 'grp_whole_home',
        groupName: 'Whole-Home Sync',
        isGroupLeader: false,
        trackTitle: 'Glass Pavilion (Spatial Mix)',
        artistName: 'Nexus Ambient Ensemble',
        latencyDriftMs: 0.0,
        updatedAt: now,
      ),
      MediaPlayerModel(
        id: 'spk_patio_audio',
        name: 'Patio Weatherproof Audio',
        room: 'Patio',
        protocol: 'Matter over Wi-Fi',
        isPowered: true,
        isPlaying: false,
        isMuted: false,
        volume: 35,
        groupId: null,
        groupName: null,
        isGroupLeader: false,
        trackTitle: 'Glass Pavilion (Spatial Mix)',
        artistName: 'Nexus Ambient Ensemble',
        latencyDriftMs: 0.0,
        updatedAt: now,
      ),
    ];
  }

  @override
  AppDatabase get appDatabase => throw UnimplementedError();

  @override
  MatterNativeBridge get matterBridge => throw UnimplementedError();

  @override
  Future<List<MediaPlayerModel>> getAllSpeakers() async => List.from(speakers);

  @override
  Future<void> registerSpeaker(MediaPlayerModel speaker) async {
    speakers.add(speaker);
  }

  @override
  Future<void> setZoneVolume(String speakerId, int volume) async {
    bridgeInvocations.add('setZoneVolume:$speakerId:$volume');
    final idx = speakers.indexWhere((s) => s.id == speakerId);
    if (idx != -1) {
      speakers[idx] = MediaPlayerModel.fromEntity(
        speakers[idx].copyWith(
          volume: volume.clamp(0, 100),
          isMuted: volume == 0,
          latencyDriftMs: 0.0,
        ),
      );
    }
  }

  @override
  Future<void> setGroupVolume({
    required String groupId,
    required List<String> speakerIds,
    required int volume,
  }) async {
    bridgeInvocations.add('setGroupVolume:$groupId:$volume');
    for (int i = 0; i < speakers.length; i++) {
      if (speakerIds.contains(speakers[i].id)) {
        speakers[i] = MediaPlayerModel.fromEntity(
          speakers[i].copyWith(
            volume: volume.clamp(0, 100),
            isMuted: volume == 0,
            latencyDriftMs: 0.0,
          ),
        );
      }
    }
  }

  @override
  Future<void> formAudioGroup({
    required String groupId,
    required String groupName,
    required List<String> speakerIds,
    required String trackTitle,
    required String artistName,
    bool startPlayback = true,
  }) async {
    bridgeInvocations.add('formAudioGroup:$groupId:${speakerIds.length}');
    final leaderId = speakerIds.isNotEmpty ? speakerIds.first : '';
    for (int i = 0; i < speakers.length; i++) {
      final s = speakers[i];
      if (speakerIds.contains(s.id)) {
        speakers[i] = MediaPlayerModel.fromEntity(
          s.copyWith(
            groupId: groupId,
            groupName: groupName,
            isGroupLeader: s.id == leaderId,
            isPowered: true,
            isPlaying: startPlayback,
            trackTitle: trackTitle,
            artistName: artistName,
            latencyDriftMs: 0.0,
          ),
        );
      }
    }
  }

  @override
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
    bridgeInvocations.add(
      join ? 'groupAudioZones:$speakerId' : 'ungroupAudioZone:$speakerId',
    );
    final leaderId = updatedGroupMemberIds.isNotEmpty
        ? updatedGroupMemberIds.first
        : null;
    for (int i = 0; i < speakers.length; i++) {
      final s = speakers[i];
      if (s.id == speakerId) {
        speakers[i] = MediaPlayerModel.fromEntity(
          join
              ? s.copyWith(
                  groupId: groupId,
                  groupName: groupName,
                  isGroupLeader: s.id == leaderId,
                  isPowered: true,
                  isPlaying: groupIsPlaying,
                  trackTitle: trackTitle,
                  artistName: artistName,
                  latencyDriftMs: 0.0,
                )
              : s.copyWith(
                  clearGroup: true,
                  isPlaying: false,
                  latencyDriftMs: 0.0,
                ),
        );
      } else if (s.isGrouped) {
        speakers[i] = MediaPlayerModel.fromEntity(
          s.copyWith(isGroupLeader: s.id == leaderId, latencyDriftMs: 0.0),
        );
      }
    }
  }

  @override
  Future<void> ungroupAll(String groupId) async {
    bridgeInvocations.add('ungroupAll:$groupId');
    for (int i = 0; i < speakers.length; i++) {
      if (speakers[i].groupId == groupId) {
        speakers[i] = MediaPlayerModel.fromEntity(
          speakers[i].copyWith(clearGroup: true, latencyDriftMs: 0.0),
        );
      }
    }
  }

  @override
  Future<void> togglePlayback({
    required String targetId,
    required bool isPlaying,
    required bool isGroup,
    required List<String> speakerIds,
  }) async {
    bridgeInvocations.add('togglePlayback:$targetId:$isPlaying');
    for (int i = 0; i < speakers.length; i++) {
      if (speakerIds.contains(speakers[i].id)) {
        speakers[i] = MediaPlayerModel.fromEntity(
          speakers[i].copyWith(
            isPowered: true,
            isPlaying: isPlaying,
            latencyDriftMs: 0.0,
          ),
        );
      }
    }
  }

  @override
  Future<void> toggleMute(String speakerId, bool isMuted) async {
    bridgeInvocations.add('toggleMute:$speakerId:$isMuted');
    final idx = speakers.indexWhere((s) => s.id == speakerId);
    if (idx != -1) {
      speakers[idx] = MediaPlayerModel.fromEntity(
        speakers[idx].copyWith(isMuted: isMuted),
      );
    }
  }

  @override
  Future<void> updateTrack({
    required List<String> speakerIds,
    required String trackTitle,
    required String artistName,
  }) async {
    bridgeInvocations.add('updateTrack:$trackTitle');
    for (int i = 0; i < speakers.length; i++) {
      if (speakerIds.contains(speakers[i].id)) {
        speakers[i] = MediaPlayerModel.fromEntity(
          speakers[i].copyWith(
            trackTitle: trackTitle,
            artistName: artistName,
            latencyDriftMs: 0.0,
          ),
        );
      }
    }
  }
}

class FakeEnergyRepository implements EnergyRepository {
  List<BillingTariffModel> tariffs;
  final EnergyTelemetryModel? initialTelemetry;

  FakeEnergyRepository({
    List<BillingTariffModel>? initialTariffs,
    this.initialTelemetry,
  }) : tariffs = initialTariffs != null
           ? List.from(initialTariffs)
           : EnergyRepository.defaultHistoricalTariffs();

  @override
  AppDatabase? get appDatabase => null;

  @override
  MatterNativeBridge get matterBridge => throw UnimplementedError();

  @override
  Stream<EnergyTelemetryModel> getTelemetryStream() {
    if (initialTelemetry != null) {
      return Stream.value(initialTelemetry!);
    }
    return const Stream.empty();
  }

  @override
  List<EnergyHourlyDataPoint> get24HourEnergyProfile() {
    final points = <EnergyHourlyDataPoint>[];
    for (int h = 0; h < 24; h++) {
      double solar = 0.0;
      if (h >= 6 && h <= 18) {
        final angle = (h - 6) / 12 * pi;
        solar = 5.2 * sin(angle);
        if (solar < 0) solar = 0;
      }

      double load = 1.2;
      if (h >= 7 && h <= 9) {
        load = 3.4 + 0.4 * sin((h - 7) / 2 * pi);
      } else if (h >= 17 && h <= 22) {
        load = 4.2 + 0.6 * sin((h - 17) / 5 * pi);
      } else if (h >= 10 && h <= 16) {
        load = 2.1;
      }

      points.add(
        EnergyHourlyDataPoint(
          hour: h,
          solarKwh: double.parse(solar.toStringAsFixed(2)),
          loadKwh: double.parse(load.toStringAsFixed(2)),
        ),
      );
    }
    return points;
  }

  @override
  Future<List<BillingTariffModel>> getHistoricalTariffs() async =>
      List.from(tariffs);

  @override
  Future<void> upsertTariff(BillingTariffModel tariff) async {
    final idx = tariffs.indexWhere((t) => t.id == tariff.id);
    if (idx != -1) {
      tariffs[idx] = tariff;
    } else {
      tariffs.add(tariff);
    }
  }

  @override
  List<PowerConsumerItem> getTopConsumers({
    double usdPerKwh = 0.16,
    double pkrPerKwh = 48.0,
  }) {
    return [
      PowerConsumerItem(
        name: 'Living Climate Controller (HVAC)',
        room: 'Living Room',
        currentWatts: 840.0,
        monthlyKwh: 242.0,
        monthlyCostUsd: 242.0 * usdPerKwh,
        monthlyCostPkr: 242.0 * pkrPerKwh,
      ),
      PowerConsumerItem(
        name: 'Culinary Induction & Luminaire',
        room: 'Kitchen',
        currentWatts: 185.0,
        monthlyKwh: 58.0,
        monthlyCostUsd: 58.0 * usdPerKwh,
        monthlyCostPkr: 58.0 * pkrPerKwh,
      ),
    ];
  }
}
