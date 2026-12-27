import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/shared/widgets/salomon_shell.dart';
import 'package:vessel_app/features/onboarding/view/onboarding_screen.dart';
import 'package:vessel_app/features/dashboard/view/dashboard_screen.dart';
import 'package:vessel_app/features/finance/view/finance_screen.dart';
import 'package:vessel_app/features/focus/view/focus_screen.dart';
import 'package:vessel_app/features/diary/view/diary_screen.dart';
import 'package:vessel_app/features/calendar/view/calendar_screen.dart';
import 'package:vessel_app/features/calendar/view/activity_form_screen.dart';
import 'package:vessel_app/features/splash/view/splash_screen.dart';
import 'package:vessel_app/features/settings/view/settings_screen.dart';
import 'package:vessel_app/features/avatar/view/avatar_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Nota T6: no se hace watch(dbProvider) acá a propósito; el redirect
  // lee el perfil cacheado de currentUserProvider (fallback a DB una vez).

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) async {
      final isSplash = state.matchedLocation == '/splash';
      if (isSplash) return null;

      // T6: leer el perfil del caché; solo ir a DB si aún no se resolvió.
      final cached = ref.read(currentUserProvider);
      final user = cached.hasValue
          ? cached.value
          : await ref.read(currentUserProvider.future);
      final isOnboarding = state.matchedLocation == '/onboarding';

      if (user == null) {
        // If not onboarded, they must go to /onboarding
        return isOnboarding ? null : '/onboarding';
      }

      // If onboarded and trying to go to onboarding, redirect to home
      if (isOnboarding) {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'avatar',
            name: 'settings-avatar',
            builder: (context, state) => const AvatarScreen(),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) {
          return SalomonShell(child: child);
        },
        routes: [
          GoRoute(
            path: '/home',
            name: 'home',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/finance',
            name: 'finance',
            builder: (context, state) => const FinanceScreen(),
          ),
          GoRoute(
            path: '/focus',
            name: 'focus',
            builder: (context, state) => const FocusScreen(),
          ),
          GoRoute(
            path: '/diary',
            name: 'diary',
            builder: (context, state) => const DiaryScreen(),
          ),
          GoRoute(
            path: '/calendar',
            name: 'calendar',
            builder: (context, state) => const CalendarScreen(),
            routes: [
              GoRoute(
                path: 'new',
                name: 'calendar-new',
                builder: (context, state) => const ActivityFormScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
