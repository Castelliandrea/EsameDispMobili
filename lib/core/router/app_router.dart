import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/roles/presentation/tactical_roles_page.dart';

import '../providers.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/home/presentation/access_pages.dart';
import '../../features/players/presentation/roster_page.dart';
import '../../features/trainings/presentation/training_sessions_page.dart';
import '../../features/matches/presentation/matches_page.dart';
import '../../features/tactics/presentation/tactical_formations_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/profile/presentation/profile_page.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final access = ref.watch(accessControllerProvider);
  final router = GoRouter(
    initialLocation: '/contesto',
    refreshListenable: access,
    redirect: (context, state) {
      final path = state.uri.path;
      if (!access.signedIn) return path == '/login' ? null : '/login';
      if (access.loading) return path == '/caricamento' ? null : '/caricamento';
      if (!access.ready || !access.hasContext) {
        return path == '/contesto' ? null : '/contesto';
      }
      if (path == '/login' || path == '/caricamento') return access.homePath;
      if (path == '/coach' && !access.isCoach) return access.homePath;
      if (path == '/player' && !access.isPlayer) return access.homePath;
      if (path == '/rosa' && !access.isCoach) {
        return access.homePath;
      }
      if (path == '/ruoli' && !access.isCoach) {
        return access.homePath;
      }
      if (path == '/allenamenti' && !access.isCoach) {
        return access.homePath;
      }
      if (path == '/partite' && !access.isCoach) {
        return access.homePath;
      }
      if (path == '/moduli' && !access.isCoach) {
        return access.homePath;
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(
        path: '/caricamento',
        builder: (context, state) => const AccessLoadingPage(),
      ),
      GoRoute(
        path: '/contesto',
        builder: (context, state) => ContextSelectionPage(access: access),
      ),
      GoRoute(
        path: '/coach',
        builder: (context, state) => RoleHomePage(access: access, coach: true),
      ),
      GoRoute(
        path: '/player',
        builder: (context, state) => RoleHomePage(access: access, coach: false),
      ),
      GoRoute(
        path: '/rosa',
        builder: (context, state) {
          return RosterPage(seasonId: access.seasonId!);
        },
      ),
      GoRoute(
        path: '/ruoli',
        builder: (context, state) {
          return TacticalRolesPage(seasonId: access.seasonId!);
        },
      ),
      GoRoute(
        path: '/allenamenti',
        builder: (context, state) {
          return TrainingSessionsPage(seasonId: access.seasonId!);
        },
      ),
      GoRoute(
        path: '/partite',
        builder: (context, state) {
          return MatchesPage(seasonId: access.seasonId!);
        },
      ),
      GoRoute(
        path: '/moduli',
        builder: (context, state) {
          return TacticalFormationsPage(seasonId: access.seasonId!);
        },
      ),
      GoRoute(
        path: '/impostazioni',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/profilo',
        builder: (context, state) => ProfilePage(access: access),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
