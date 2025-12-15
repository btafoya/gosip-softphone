import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/calls/presentation/screens/active_call_screen.dart';
import '../../features/call_history/presentation/screens/call_history_screen.dart';
import '../../features/contacts/presentation/screens/contacts_screen.dart';
import '../../features/dialer/presentation/screens/dialer_screen.dart';
import '../../features/messages/presentation/screens/conversations_screen.dart';
import '../../features/messages/presentation/screens/chat_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/voicemail/presentation/screens/voicemail_screen.dart';
import '../../shared/widgets/main_scaffold.dart';
import 'routes.dart';

/// Global navigation key
final rootNavigatorKey = GlobalKey<NavigatorState>();
final shellNavigatorKey = GlobalKey<NavigatorState>();

/// Router provider
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.dialer,
    debugLogDiagnostics: true,
    redirect: (context, state) {
      // TODO: Add authentication redirect logic
      // final isLoggedIn = ref.read(authStateProvider).isLoggedIn;
      // if (!isLoggedIn && !state.matchedLocation.startsWith(Routes.login)) {
      //   return Routes.login;
      // }
      return null;
    },
    routes: [
      // Login route (outside shell)
      GoRoute(
        path: Routes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),

      // Active call route (outside shell, full screen)
      GoRoute(
        path: Routes.activeCall,
        name: 'activeCall',
        builder: (context, state) {
          final callId = state.extra as String?;
          return ActiveCallScreen(callId: callId);
        },
      ),

      // Main app shell with bottom navigation
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) => MainScaffold(child: child),
        routes: [
          GoRoute(
            path: Routes.dialer,
            name: 'dialer',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DialerScreen(),
            ),
          ),
          GoRoute(
            path: Routes.callHistory,
            name: 'callHistory',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CallHistoryScreen(),
            ),
          ),
          GoRoute(
            path: Routes.contacts,
            name: 'contacts',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ContactsScreen(),
            ),
          ),
          GoRoute(
            path: Routes.messages,
            name: 'messages',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ConversationsScreen(),
            ),
            routes: [
              GoRoute(
                path: ':conversationId',
                name: 'chat',
                builder: (context, state) {
                  final conversationId = state.pathParameters['conversationId']!;
                  return ChatScreen(conversationId: conversationId);
                },
              ),
            ],
          ),
          GoRoute(
            path: Routes.voicemail,
            name: 'voicemail',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: VoicemailScreen(),
            ),
          ),
          GoRoute(
            path: Routes.settings,
            name: 'settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});
