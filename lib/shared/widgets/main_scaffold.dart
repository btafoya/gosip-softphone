import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../services/sip/sip_service.dart';

/// Main scaffold with bottom navigation
class MainScaffold extends ConsumerWidget {
  const MainScaffold({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sipState = ref.watch(sipRegistrationStateProvider);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _calculateSelectedIndex(context),
        onDestinationSelected: (index) => _onItemTapped(index, context),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dialpad_outlined),
            selectedIcon: Icon(Icons.dialpad),
            label: 'Dialer',
          ),
          const NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Recents',
          ),
          const NavigationDestination(
            icon: Icon(Icons.contacts_outlined),
            selectedIcon: Icon(Icons.contacts),
            label: 'Contacts',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: false, // TODO: Show unread count
              child: const Icon(Icons.message_outlined),
            ),
            selectedIcon: const Icon(Icons.message),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: false, // TODO: Show voicemail count
              child: const Icon(Icons.voicemail_outlined),
            ),
            selectedIcon: const Icon(Icons.voicemail),
            label: 'Voicemail',
          ),
        ],
      ),
    );
  }

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;

    if (location.startsWith(Routes.dialer)) return 0;
    if (location.startsWith(Routes.callHistory)) return 1;
    if (location.startsWith(Routes.contacts)) return 2;
    if (location.startsWith(Routes.messages)) return 3;
    if (location.startsWith(Routes.voicemail)) return 4;

    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go(Routes.dialer);
        break;
      case 1:
        context.go(Routes.callHistory);
        break;
      case 2:
        context.go(Routes.contacts);
        break;
      case 3:
        context.go(Routes.messages);
        break;
      case 4:
        context.go(Routes.voicemail);
        break;
    }
  }
}

/// Status indicator widget for SIP registration
class SipStatusIndicator extends ConsumerWidget {
  const SipStatusIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sipState = ref.watch(sipRegistrationStateProvider);

    return sipState.when(
      data: (state) {
        Color color;
        String tooltip;

        switch (state) {
          case SipRegistrationState.registered:
            color = Colors.green;
            tooltip = 'Connected';
            break;
          case SipRegistrationState.registering:
            color = Colors.orange;
            tooltip = 'Connecting...';
            break;
          case SipRegistrationState.unregistered:
            color = Colors.grey;
            tooltip = 'Disconnected';
            break;
          case SipRegistrationState.registrationFailed:
            color = Colors.red;
            tooltip = 'Connection failed';
            break;
          case SipRegistrationState.unregistering:
            color = Colors.orange;
            tooltip = 'Disconnecting...';
            break;
        }

        return Tooltip(
          message: tooltip,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        );
      },
      loading: () => const SizedBox(
        width: 12,
        height: 12,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      error: (_, __) => Container(
        width: 12,
        height: 12,
        decoration: const BoxDecoration(
          color: Colors.red,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
