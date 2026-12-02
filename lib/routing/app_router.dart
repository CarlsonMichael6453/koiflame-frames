import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../screens/album_screen.dart';
import '../screens/check_email_screen.dart';
import '../screens/frame_player_screen.dart';
import '../screens/frame_setup_screen.dart';
import '../screens/home_screen.dart';
import '../screens/join_screen.dart';
import '../screens/sign_in_screen.dart';
import '../screens/sign_up_screen.dart';
import '../screens/welcome_screen.dart';
import '../state/session_controller.dart';

GoRouter buildRouter(SessionController session) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: session,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final pin = state.pathParameters['pin'];
      if (pin != null) session.rememberPin(pin);

      const publicPages = {'/welcome', '/sign-in', '/sign-up', '/check-email'};

      if (!session.isSignedIn) {
        return publicPages.contains(location) ? null : '/welcome';
      }

      final pending = session.pendingPin;
      const sendToJoin = {
        '/',
        '/home',
        '/welcome',
        '/sign-in',
        '/sign-up',
        '/check-email',
      };
      if (pending != null &&
          pending.length == 6 &&
          location != '/join/$pending' &&
          sendToJoin.contains(location)) {
        return '/join/$pending';
      }

      if (session.shouldAutoStart && (location == '/' || location == '/home')) {
        return '/frame/play';
      }

      if (location == '/' || publicPages.contains(location)) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SizedBox.shrink()),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/sign-up',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/check-email',
        builder: (context, state) =>
            CheckEmailScreen(email: state.uri.queryParameters['email'] ?? ''),
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/albums/:id',
        builder: (context, state) =>
            AlbumScreen(albumId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/join',
        builder: (context, state) => const JoinScreen(initialPin: ''),
      ),
      GoRoute(
        path: '/join/:pin',
        builder: (context, state) =>
            JoinScreen(initialPin: state.pathParameters['pin'] ?? ''),
      ),
      GoRoute(
        path: '/frame',
        builder: (context, state) => const FrameSetupScreen(),
      ),
      GoRoute(
        path: '/frame/play',
        builder: (context, state) => const FramePlayerScreen(),
      ),
    ],
  );
}
