import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../services/api/voicemails_api.dart';
import '../../../../services/audio/audio_service.dart';
import '../../../../shared/models/voicemail.dart';

/// Voicemails list provider
final voicemailsProvider =
    FutureProvider.autoDispose<List<Voicemail>>((ref) async {
  final api = ref.watch(voicemailsApiProvider);
  final response = await api.getVoicemails();
  return response.items;
});

/// Currently playing voicemail provider
final playingVoicemailProvider = StateProvider<String?>((ref) => null);

/// Voicemail list screen
class VoicemailScreen extends ConsumerWidget {
  const VoicemailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final voicemailsAsync = ref.watch(voicemailsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Voicemail'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(voicemailsProvider),
          ),
        ],
      ),
      body: voicemailsAsync.when(
        data: (voicemails) {
          if (voicemails.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.voicemail_outlined,
                    size: 64,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No voicemails',
                    style: context.textTheme.titleMedium?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.refresh(voicemailsProvider.future),
            child: ListView.builder(
              itemCount: voicemails.length,
              itemBuilder: (context, index) {
                final voicemail = voicemails[index];
                return _VoicemailTile(voicemail: voicemail);
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Failed to load voicemails\n$error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(voicemailsProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Voicemail list tile with player
class _VoicemailTile extends ConsumerStatefulWidget {
  const _VoicemailTile({required this.voicemail});

  final Voicemail voicemail;

  @override
  ConsumerState<_VoicemailTile> createState() => _VoicemailTileState();
}

class _VoicemailTileState extends ConsumerState<_VoicemailTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final playingId = ref.watch(playingVoicemailProvider);
    final isPlaying = playingId == widget.voicemail.id;
    final audioService = ref.watch(audioServiceProvider);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          ListTile(
            onTap: () {
              setState(() {
                _expanded = !_expanded;
              });
            },
            leading: Stack(
              children: [
                CircleAvatar(
                  backgroundColor: widget.voicemail.isRead
                      ? context.colorScheme.surfaceContainerHighest
                      : AppColors.voicemailUnread.withOpacity(0.1),
                  child: Icon(
                    Icons.voicemail,
                    color: widget.voicemail.isRead
                        ? context.colorScheme.onSurfaceVariant
                        : AppColors.voicemailUnread,
                  ),
                ),
                if (!widget.voicemail.isRead)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: AppColors.voicemailUnread,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.voicemail.displayName.formatPhoneNumber(),
                    style: TextStyle(
                      fontWeight: widget.voicemail.isRead
                          ? FontWeight.normal
                          : FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  widget.voicemail.timestamp.formatRelative(),
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            subtitle: Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 14,
                  color: context.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  widget.voicemail.formattedDuration,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (widget.voicemail.isUrgent) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'URGENT',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            trailing: Icon(
              _expanded ? Icons.expand_less : Icons.expand_more,
            ),
          ),

          // Expanded content
          if (_expanded) ...[
            const Divider(height: 1),

            // Audio player controls
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Playback controls
                  Row(
                    children: [
                      IconButton.filled(
                        onPressed: () => _togglePlayback(audioService),
                        icon: Icon(
                          isPlaying && audioService.isVoicemailPlaying
                              ? Icons.pause
                              : Icons.play_arrow,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: StreamBuilder<Duration?>(
                          stream: audioService.voicemailPositionStream,
                          builder: (context, snapshot) {
                            final position =
                                snapshot.data ?? Duration.zero;
                            final duration = widget.voicemail.durationObj;
                            return Column(
                              children: [
                                Slider(
                                  value: position.inSeconds
                                      .toDouble()
                                      .clamp(0, duration.inSeconds.toDouble()),
                                  max: duration.inSeconds.toDouble(),
                                  onChanged: isPlaying
                                      ? (value) {
                                          audioService.seekVoicemail(
                                            Duration(seconds: value.toInt()),
                                          );
                                        }
                                      : null,
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      position.format(),
                                      style: context.textTheme.bodySmall,
                                    ),
                                    Text(
                                      duration.format(),
                                      style: context.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  // Transcript (if available)
                  if (widget.voicemail.transcript != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Transcript',
                      style: context.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.voicemail.transcript!,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],

                  // Actions
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          // TODO: Call back
                        },
                        icon: const Icon(Icons.call),
                        label: const Text('Call Back'),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () => _deleteVoicemail(),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _togglePlayback(AudioService audioService) async {
    final playingId = ref.read(playingVoicemailProvider);

    if (playingId == widget.voicemail.id && audioService.isVoicemailPlaying) {
      await audioService.pauseVoicemail();
    } else if (playingId == widget.voicemail.id) {
      await audioService.resumeVoicemail();
    } else {
      // Stop any current playback
      if (playingId != null) {
        await audioService.stopVoicemail();
      }

      // Start new playback
      ref.read(playingVoicemailProvider.notifier).state = widget.voicemail.id;

      final api = ref.read(voicemailsApiProvider);
      final audioUrl = api.getVoicemailAudioUrl(widget.voicemail.id);
      await audioService.playVoicemail(audioUrl);

      // Mark as read
      if (!widget.voicemail.isRead) {
        await api.markAsRead(widget.voicemail.id);
        ref.invalidate(voicemailsProvider);
      }
    }
  }

  Future<void> _deleteVoicemail() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Voicemail'),
        content: const Text('Are you sure you want to delete this voicemail?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final api = ref.read(voicemailsApiProvider);
        await api.deleteVoicemail(widget.voicemail.id);
        ref.invalidate(voicemailsProvider);
      } catch (e) {
        if (mounted) {
          context.showSnackBar('Failed to delete voicemail: $e', isError: true);
        }
      }
    }
  }
}
