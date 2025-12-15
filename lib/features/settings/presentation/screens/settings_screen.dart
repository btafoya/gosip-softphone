import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../services/sip/sip_service.dart';
import '../../../../services/storage/storage_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Settings screen
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final sipState = ref.watch(sipRegistrationStateProvider);
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          // Account section
          _SectionHeader(title: 'Account'),
          ListTile(
            leading: CircleAvatar(
              backgroundColor: context.colorScheme.primaryContainer,
              child: Text(
                user?.initials ?? '?',
                style: TextStyle(
                  color: context.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            title: Text(user?.name ?? 'Not signed in'),
            subtitle: Text(user?.extension ?? ''),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // TODO: Account details screen
            },
          ),

          // Connection status
          sipState.when(
            data: (state) => ListTile(
              leading: Icon(
                Icons.cloud,
                color: state == SipRegistrationState.registered
                    ? Colors.green
                    : Colors.red,
              ),
              title: const Text('Connection Status'),
              subtitle: Text(_getStatusText(state)),
              trailing: state == SipRegistrationState.registered
                  ? null
                  : TextButton(
                      onPressed: () {
                        // TODO: Reconnect
                      },
                      child: const Text('Reconnect'),
                    ),
            ),
            loading: () => const ListTile(
              leading: CircularProgressIndicator(),
              title: Text('Connection Status'),
              subtitle: Text('Connecting...'),
            ),
            error: (_, __) => const ListTile(
              leading: Icon(Icons.error, color: Colors.red),
              title: Text('Connection Status'),
              subtitle: Text('Error'),
            ),
          ),

          const Divider(),

          // Appearance section
          _SectionHeader(title: 'Appearance'),
          ListTile(
            leading: const Icon(Icons.brightness_6),
            title: const Text('Theme'),
            subtitle: Text(_getThemeName(themeMode)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showThemeDialog(context, ref),
          ),

          const Divider(),

          // Audio section
          _SectionHeader(title: 'Audio'),
          ListTile(
            leading: const Icon(Icons.volume_up),
            title: const Text('Default Audio Output'),
            subtitle: Text(StorageService.getAudioOutput().capitalize()),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showAudioOutputDialog(context, ref),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications),
            title: const Text('Notifications'),
            subtitle: const Text('Receive call and message alerts'),
            value: StorageService.getNotificationsEnabled(),
            onChanged: (value) {
              StorageService.setNotificationsEnabled(value);
              // TODO: Update notification permissions
            },
          ),

          const Divider(),

          // Security section
          _SectionHeader(title: 'Security'),
          SwitchListTile(
            secondary: const Icon(Icons.fingerprint),
            title: const Text('Biometric Authentication'),
            subtitle: const Text('Use fingerprint or face to unlock'),
            value: StorageService.getBiometricEnabled(),
            onChanged: (value) {
              StorageService.setBiometricEnabled(value);
            },
          ),

          const Divider(),

          // About section
          _SectionHeader(title: 'About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Version'),
            subtitle: const Text('1.0.0'),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Terms of Service'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () {
              // TODO: Open terms
            },
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () {
              // TODO: Open privacy policy
            },
          ),

          const Divider(),

          // Sign out
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text(
              'Sign Out',
              style: TextStyle(color: Colors.red),
            ),
            onTap: () => _handleSignOut(context, ref),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  String _getStatusText(SipRegistrationState state) {
    switch (state) {
      case SipRegistrationState.registered:
        return 'Connected';
      case SipRegistrationState.registering:
        return 'Connecting...';
      case SipRegistrationState.unregistered:
        return 'Disconnected';
      case SipRegistrationState.registrationFailed:
        return 'Connection failed';
      case SipRegistrationState.unregistering:
        return 'Disconnecting...';
    }
  }

  String _getThemeName(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'System';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }

  void _showThemeDialog(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.read(themeModeProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ThemeMode.values.map((mode) {
            return RadioListTile<ThemeMode>(
              title: Text(_getThemeName(mode)),
              value: mode,
              groupValue: currentTheme,
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeModeProvider.notifier).state = value;
                  StorageService.setThemeMode(value.name);
                  Navigator.pop(context);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showAudioOutputDialog(BuildContext context, WidgetRef ref) {
    final currentOutput = StorageService.getAudioOutput();
    final outputs = ['earpiece', 'speaker'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Default Audio Output'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: outputs.map((output) {
            return RadioListTile<String>(
              title: Text(output.capitalize()),
              value: output,
              groupValue: currentOutput,
              onChanged: (value) {
                if (value != null) {
                  StorageService.setAudioOutput(value);
                  Navigator.pop(context);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _handleSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authStateProvider.notifier).logout();
      if (context.mounted) {
        context.go(Routes.login);
      }
    }
  }
}

/// Section header widget
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: context.textTheme.labelSmall?.copyWith(
          color: context.colorScheme.primary,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
