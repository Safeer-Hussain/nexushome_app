import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../domain/entities/media_player_entity.dart';
import '../providers/audio_group_provider.dart';

class MultiZoneAudioSheet extends ConsumerStatefulWidget {
  const MultiZoneAudioSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const MultiZoneAudioSheet(),
    );
  }

  @override
  ConsumerState<MultiZoneAudioSheet> createState() =>
      _MultiZoneAudioSheetState();
}

class _MultiZoneAudioSheetState extends ConsumerState<MultiZoneAudioSheet> {
  double? _draggingGroupVol;
  final Map<String, double> _draggingZoneVols = {};

  static const List<Map<String, String>> _presets = [
    {
      'title': 'Glass Pavilion (Spatial Mix)',
      'artist': 'Nexus Ambient Ensemble',
    },
    {'title': 'Midnight Acoustic Lo-Fi', 'artist': 'Nordic Chamber Sessions'},
    {'title': 'Solar Studio Focus', 'artist': 'Minimal Architecture Audio'},
  ];

  @override
  Widget build(BuildContext context) {
    final audioState = ref.watch(mediaAudioProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final grouped = audioState.groupedSpeakers;
    final hasGroup = grouped.isNotEmpty;
    final effectiveMasterVol =
        _draggingGroupVol?.round() ?? audioState.groupMasterVolume;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Multi-Zone Audio Controller',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Matter Cast 1.3 • PTP Clock Sync (${audioState.maxDriftMs.toStringAsFixed(1)} ms drift)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: hasGroup
                          ? colorScheme.primaryContainer
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      hasGroup ? '${grouped.length} Synced' : 'Standalone',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: hasGroup
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Group Master Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: hasGroup
                        ? colorScheme.primary.withValues(alpha: 0.4)
                        : colorScheme.outlineVariant,
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.speaker_group_rounded,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                audioState.activeTrackTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                '${audioState.activeArtistName} • ${audioState.activeGroupName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filled(
                          tooltip: audioState.isGroupPlaying
                              ? 'Pause Group Playback'
                              : 'Play Group Synchronized',
                          icon: Icon(
                            audioState.isGroupPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          onPressed: hasGroup
                              ? () {
                                  ref
                                      .read(mediaAudioProvider.notifier)
                                      .toggleGroupPlayback();
                                }
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _presets.map((preset) {
                          final selected =
                              preset['title'] == audioState.activeTrackTitle;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: Text(
                                preset['title']!.split(' (').first,
                                style: const TextStyle(fontSize: 11),
                              ),
                              selected: selected,
                              onSelected: (_) {
                                ref
                                    .read(mediaAudioProvider.notifier)
                                    .selectTrack(
                                      trackTitle: preset['title']!,
                                      artistName: preset['artist']!,
                                    );
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Uniform Group Master Volume',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          '$effectiveMasterVol%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: hasGroup
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      key: const Key('slider_group_master_volume'),
                      value: effectiveMasterVol.toDouble(),
                      min: 0,
                      max: 100,
                      divisions: 100,
                      activeColor: colorScheme.primary,
                      onChanged: hasGroup
                          ? (val) {
                              setState(() => _draggingGroupVol = val);
                            }
                          : null,
                      onChangeEnd: hasGroup
                          ? (val) {
                              setState(() => _draggingGroupVol = null);
                              ref
                                  .read(mediaAudioProvider.notifier)
                                  .setGroupMasterVolume(val.round());
                            }
                          : null,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            icon: const Icon(Icons.link_rounded, size: 16),
                            label: const Text('Group All Zones'),
                            onPressed: audioState.speakers.isEmpty
                                ? null
                                : () {
                                    ref
                                        .read(mediaAudioProvider.notifier)
                                        .formWholeHomeGroup();
                                    AppFeedback.showSuccess(
                                      context,
                                      'Whole-Home Audio Group formed across ${audioState.speakers.length} zones (0.0ms drift).',
                                    );
                                  },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.link_off_rounded, size: 16),
                            label: const Text('Ungroup All'),
                            onPressed: hasGroup
                                ? () {
                                    ref
                                        .read(mediaAudioProvider.notifier)
                                        .ungroupAll();
                                    AppFeedback.showInfo(
                                      context,
                                      'All speakers separated into independent room zones.',
                                    );
                                  }
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Smart Speaker Zones (${audioState.speakers.length})',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              ...audioState.speakers.map(
                (speaker) => _buildZoneCard(speaker, colorScheme),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildZoneCard(MediaPlayerEntity speaker, ColorScheme colorScheme) {
    final zoneVol = _draggingZoneVols[speaker.id]?.round() ?? speaker.volume;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: speaker.isGrouped
          ? colorScheme.surfaceContainerHigh
          : colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: speaker.isGrouped
              ? colorScheme.primary.withValues(alpha: 0.35)
              : colorScheme.outlineVariant,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  speaker.isGrouped
                      ? Icons.speaker_group_rounded
                      : Icons.speaker_rounded,
                  size: 20,
                  color: speaker.isGrouped
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        speaker.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        '${speaker.room} • ${speaker.protocol}${speaker.isGroupLeader ? ' • Clock Leader' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                FilterChip(
                  showCheckmark: false,
                  label: Text(
                    speaker.isGrouped ? 'Grouped' : 'Solo',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: speaker.isGrouped
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  selected: speaker.isGrouped,
                  selectedColor: colorScheme.primaryContainer,
                  onSelected: (_) {
                    ref
                        .read(mediaAudioProvider.notifier)
                        .toggleSpeakerInGroup(speaker.id);
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: speaker.isPlaying ? 'Pause Zone' : 'Play Zone',
                  icon: Icon(
                    speaker.isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_filled_rounded,
                    color: colorScheme.primary,
                  ),
                  onPressed: () {
                    ref
                        .read(mediaAudioProvider.notifier)
                        .toggleZonePlayback(speaker.id);
                  },
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: speaker.isMuted ? 'Unmute Zone' : 'Mute Zone',
                  icon: Icon(
                    speaker.isMuted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    size: 18,
                    color: speaker.isMuted
                        ? colorScheme.error
                        : colorScheme.onSurfaceVariant,
                  ),
                  onPressed: () {
                    ref
                        .read(mediaAudioProvider.notifier)
                        .toggleZoneMute(speaker.id);
                  },
                ),
                Expanded(
                  child: Slider(
                    key: Key('slider_zone_volume_${speaker.id}'),
                    value: zoneVol.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 100,
                    activeColor: colorScheme.secondary,
                    onChanged: (val) {
                      setState(() => _draggingZoneVols[speaker.id] = val);
                    },
                    onChangeEnd: (val) {
                      setState(() => _draggingZoneVols.remove(speaker.id));
                      ref
                          .read(mediaAudioProvider.notifier)
                          .setZoneVolume(speaker.id, val.round());
                    },
                  ),
                ),
                SizedBox(
                  width: 38,
                  child: Text(
                    speaker.isMuted ? 'Mute' : '$zoneVol%',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: speaker.isMuted
                          ? colorScheme.error
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
