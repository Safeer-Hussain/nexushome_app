import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/audio_group_provider.dart';
import '../multi_zone_audio_sheet.dart';

class AudioSyncStrip extends ConsumerWidget {
  final bool compact;

  const AudioSyncStrip({super.key, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioState = ref.watch(mediaAudioProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final groupedCount = audioState.groupedSpeakers.length;
    final totalCount = audioState.speakers.length;

    return Card(
      margin: compact
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: groupedCount > 0
              ? colorScheme.primary.withValues(alpha: 0.35)
              : colorScheme.outlineVariant,
          width: 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => MultiZoneAudioSheet.show(context),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 14,
            vertical: compact ? 8 : 10,
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(compact ? 6 : 8),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.speaker_group_rounded,
                  size: compact ? 16 : 18,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      groupedCount > 0
                          ? 'Whole-Home Audio • $groupedCount/$totalCount Synced'
                          : 'Multi-Zone Audio ($totalCount Zones)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 11.5 : 12.5,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      '${audioState.activeTrackTitle} • ${audioState.groupMasterVolume}% Vol • 0.0ms drift',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 10 : 10.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!compact) ...[
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: audioState.isGroupPlaying
                      ? 'Pause Audio Group'
                      : 'Play Audio Group',
                  icon: Icon(
                    audioState.isGroupPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 20,
                    color: colorScheme.primary,
                  ),
                  onPressed: groupedCount > 0
                      ? () {
                          ref
                              .read(mediaAudioProvider.notifier)
                              .toggleGroupPlayback();
                        }
                      : null,
                ),
              ],
              Icon(
                Icons.tune_rounded,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
