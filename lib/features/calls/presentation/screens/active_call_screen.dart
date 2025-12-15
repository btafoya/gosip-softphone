import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../services/audio/audio_service.dart';
import '../../../../services/sip/sip_service.dart';
import '../../../../shared/models/call.dart';

/// Active call screen
class ActiveCallScreen extends ConsumerStatefulWidget {
  const ActiveCallScreen({
    this.callId,
    super.key,
  });

  final String? callId;

  @override
  ConsumerState<ActiveCallScreen> createState() => _ActiveCallScreenState();
}

class _ActiveCallScreenState extends ConsumerState<ActiveCallScreen> {
  Call? _currentCall;
  Timer? _durationTimer;
  Duration _callDuration = Duration.zero;
  bool _showDialpad = false;

  @override
  void initState() {
    super.initState();
    _setupCallListener();
  }

  void _setupCallListener() {
    final sipService = ref.read(sipServiceProvider);

    sipService.callEventStream.listen((event) {
      if (!mounted) return;

      setState(() {
        _currentCall = event.call;
      });

      if (event.type == CallEventType.connected) {
        _startDurationTimer();
        ref.read(audioServiceProvider).activateCallAudio();
      }

      if (event.type == CallEventType.ended ||
          event.type == CallEventType.failed) {
        _stopDurationTimer();
        ref.read(audioServiceProvider).deactivateCallAudio();

        // Go back after a short delay
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            context.pop();
          }
        });
      }
    });
  }

  void _startDurationTimer() {
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _callDuration = Duration(seconds: timer.tick);
      });
    });
  }

  void _stopDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = null;
  }

  @override
  void dispose() {
    _stopDurationTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sipService = ref.watch(sipServiceProvider);

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Caller info section
            Expanded(
              flex: 3,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Avatar
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: context.colorScheme.primaryContainer,
                    child: Text(
                      _currentCall?.displayName.initials ?? '?',
                      style: context.textTheme.headlineLarge?.copyWith(
                        color: context.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Name/Number
                  Text(
                    _currentCall?.displayName ?? 'Unknown',
                    style: context.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Call status
                  Text(
                    _getCallStatusText(),
                    style: context.textTheme.bodyLarge?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),

                  // Duration
                  if (_currentCall?.isActive == true) ...[
                    const SizedBox(height: 8),
                    Text(
                      _callDuration.format(),
                      style: context.textTheme.titleLarge?.copyWith(
                        fontFeatures: [const FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // In-call dialpad (toggle)
            if (_showDialpad)
              Expanded(
                flex: 3,
                child: _InCallDialpad(
                  onDigitPressed: (digit) {
                    sipService.sendDtmf(digit);
                  },
                ),
              ),

            // Call controls
            Expanded(
              flex: 2,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Top row controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _CallControlButton(
                        icon: _currentCall?.isMuted == true
                            ? Icons.mic_off
                            : Icons.mic,
                        label: 'Mute',
                        isActive: _currentCall?.isMuted == true,
                        onPressed: () => sipService.toggleMute(),
                      ),
                      _CallControlButton(
                        icon: Icons.dialpad,
                        label: 'Keypad',
                        isActive: _showDialpad,
                        onPressed: () {
                          setState(() {
                            _showDialpad = !_showDialpad;
                          });
                        },
                      ),
                      _CallControlButton(
                        icon: ref.watch(audioServiceProvider).currentOutput ==
                                AudioOutputMode.speaker
                            ? Icons.volume_up
                            : Icons.volume_down,
                        label: 'Speaker',
                        isActive: ref.watch(audioServiceProvider).currentOutput ==
                            AudioOutputMode.speaker,
                        onPressed: () {
                          ref.read(audioServiceProvider).toggleSpeaker();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Bottom row controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _CallControlButton(
                        icon: _currentCall?.isOnHold == true
                            ? Icons.play_arrow
                            : Icons.pause,
                        label: _currentCall?.isOnHold == true
                            ? 'Resume'
                            : 'Hold',
                        isActive: _currentCall?.isOnHold == true,
                        onPressed: () => sipService.toggleHold(),
                      ),
                      _CallControlButton(
                        icon: Icons.add_call,
                        label: 'Add',
                        onPressed: () {
                          // TODO: Add call
                        },
                      ),
                      _CallControlButton(
                        icon: Icons.phone_forwarded,
                        label: 'Transfer',
                        onPressed: () {
                          _showTransferDialog();
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // End call button
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: FloatingActionButton(
                      onPressed: () => sipService.endCall(),
                      backgroundColor: AppColors.callEnd,
                      child: const Icon(
                        Icons.call_end,
                        size: 32,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getCallStatusText() {
    switch (_currentCall?.state) {
      case CallState.trying:
        return 'Calling...';
      case CallState.ringing:
        return 'Ringing...';
      case CallState.progress:
        return 'Connecting...';
      case CallState.confirmed:
        return 'Connected';
      case CallState.held:
        return 'On Hold';
      case CallState.ending:
        return 'Ending...';
      case CallState.ended:
        return 'Call Ended';
      case CallState.failed:
        return 'Call Failed';
      default:
        return 'Connecting...';
    }
  }

  void _showTransferDialog() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Transfer Call'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Transfer to',
            hintText: 'Enter phone number',
          ),
          keyboardType: TextInputType.phone,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                ref.read(sipServiceProvider).transferCall(controller.text);
                Navigator.pop(context);
              }
            },
            child: const Text('Transfer'),
          ),
        ],
      ),
    );
  }
}

/// Call control button widget
class _CallControlButton extends StatelessWidget {
  const _CallControlButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isActive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          onPressed: onPressed,
          icon: Icon(icon),
          style: IconButton.styleFrom(
            backgroundColor: isActive
                ? context.colorScheme.primary
                : context.colorScheme.surfaceContainerHighest,
            foregroundColor: isActive
                ? context.colorScheme.onPrimary
                : context.colorScheme.onSurface,
            minimumSize: const Size(56, 56),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: context.textTheme.labelSmall,
        ),
      ],
    );
  }
}

/// In-call dialpad for DTMF
class _InCallDialpad extends StatelessWidget {
  const _InCallDialpad({required this.onDigitPressed});

  final void Function(String digit) onDigitPressed;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      padding: const EdgeInsets.all(24),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.5,
      children: [
        for (final digit in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '*', '0', '#'])
          _DtmfButton(
            digit: digit,
            onPressed: () => onDigitPressed(digit),
          ),
      ],
    );
  }
}

class _DtmfButton extends StatelessWidget {
  const _DtmfButton({
    required this.digit,
    required this.onPressed,
  });

  final String digit;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Center(
          child: Text(
            digit,
            style: context.textTheme.titleLarge,
          ),
        ),
      ),
    );
  }
}
