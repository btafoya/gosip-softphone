import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../services/sip/sip_service.dart';
import '../../../../shared/widgets/main_scaffold.dart';
import '../widgets/dialpad.dart';

/// Dialer screen with dialpad
class DialerScreen extends ConsumerStatefulWidget {
  const DialerScreen({super.key});

  @override
  ConsumerState<DialerScreen> createState() => _DialerScreenState();
}

class _DialerScreenState extends ConsumerState<DialerScreen> {
  final _numberController = TextEditingController();

  @override
  void dispose() {
    _numberController.dispose();
    super.dispose();
  }

  void _onDigitPressed(String digit) {
    HapticFeedback.lightImpact();
    setState(() {
      _numberController.text += digit;
    });
  }

  void _onBackspace() {
    if (_numberController.text.isNotEmpty) {
      HapticFeedback.lightImpact();
      setState(() {
        _numberController.text = _numberController.text
            .substring(0, _numberController.text.length - 1);
      });
    }
  }

  void _onClear() {
    if (_numberController.text.isNotEmpty) {
      HapticFeedback.mediumImpact();
      setState(() {
        _numberController.clear();
      });
    }
  }

  Future<void> _onCall() async {
    if (_numberController.text.isEmpty) return;

    final sipService = ref.read(sipServiceProvider);

    if (!sipService.isRegistered) {
      context.showSnackBar('Not connected to server', isError: true);
      return;
    }

    try {
      final number = _numberController.text.toE164();
      await sipService.makeCall(number);
      if (mounted) {
        context.push(Routes.activeCall);
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar('Failed to start call: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sipState = ref.watch(sipRegistrationStateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dialer'),
        actions: [
          const SipStatusIndicator(),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      body: Column(
        children: [
          // Number display
          Expanded(
            flex: 2,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _numberController.text.isEmpty
                          ? 'Enter number'
                          : _numberController.text.formatPhoneNumber(),
                      style: context.textTheme.headlineLarge?.copyWith(
                        fontWeight: FontWeight.w300,
                        letterSpacing: 2,
                        color: _numberController.text.isEmpty
                            ? context.colorScheme.onSurfaceVariant
                            : context.colorScheme.onSurface,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (_numberController.text.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton.icon(
                            onPressed: _onClear,
                            icon: const Icon(Icons.clear, size: 18),
                            label: const Text('Clear'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // Dialpad
          Expanded(
            flex: 5,
            child: Dialpad(
              onDigitPressed: _onDigitPressed,
              onBackspace: _onBackspace,
              onBackspaceLongPress: _onClear,
            ),
          ),

          // Call button
          Padding(
            padding: const EdgeInsets.all(24),
            child: sipState.when(
              data: (state) => _buildCallButton(
                enabled: state == SipRegistrationState.registered &&
                    _numberController.text.isNotEmpty,
              ),
              loading: () => _buildCallButton(enabled: false),
              error: (_, __) => _buildCallButton(enabled: false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCallButton({required bool enabled}) {
    return SizedBox(
      width: 72,
      height: 72,
      child: FloatingActionButton(
        onPressed: enabled ? _onCall : null,
        backgroundColor: enabled ? AppColors.callAnswer : Colors.grey,
        child: const Icon(
          Icons.call,
          size: 32,
          color: Colors.white,
        ),
      ),
    );
  }
}
