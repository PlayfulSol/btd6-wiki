import 'package:go_router/go_router.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:material_ui/material_ui.dart';
import '/presentation/screens/tower/single_tower.dart';
import '/presentation/screens/hero/single_hero.dart';
import '/presentation/screens/hero/hero_skins.dart';
import '/presentation/screens/bloon/single_bloon.dart';
import '/presentation/screens/bloon/boss_bloon.dart';
import '/presentation/screens/maps/single_map.dart';
import '/presentation/screens/misc/favorite_screen.dart';
import '/main.dart';
import '/analytics/analytics.dart';
import '/utilities/constants.dart';

/// Page for a detail route. go_router keys pages by the route pattern
/// (`/bloons/:id`), so `context.go('/bloons/blue')` from `/bloons/red` would
/// reuse the open page and its State and never reload. Keying by the real
/// path gives every id its own page.
Page<void> _detailPage(GoRouterState state, Widget child) =>
    MaterialPage<void>(key: ValueKey<String>(state.uri.path), child: child);

class AppRouter {
  final FirebaseAnalytics analytics;
  final Map<String, dynamic> baseEntities;

  AppRouter({
    required this.analytics,
    required this.baseEntities,
  });

  late final GoRouter router = GoRouter(
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final location = state.uri.path;
      if (location == '/' || location.isEmpty) {
        return '/towers';
      }
      return null;
    },
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.uri.path}'),
      ),
    ),
    routes: [
      GoRoute(
        path: '/towers',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: MyHomePage(
            analyticsHelper: AnalyticsHelper(analytics),
            baseEntities: baseEntities,
            initialPageIndex: kTowersIndex,
          ),
        ),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id']!;
              return _detailPage(
                state,
                SingleTower(
                  towerId: id,
                  analyticsHelper: AnalyticsHelper(analytics),
                ),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/heroes',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: MyHomePage(
            analyticsHelper: AnalyticsHelper(analytics),
            baseEntities: baseEntities,
            initialPageIndex: kHeroesIndex,
          ),
        ),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id']!;
              return _detailPage(
                state,
                SingleHero(
                  heroId: id,
                  analyticsHelper: AnalyticsHelper(analytics),
                ),
              );
            },
            routes: [
              GoRoute(
                path: 'skins',
                pageBuilder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return _detailPage(
                    state,
                    HeroSkins(
                      heroId: id,
                      analyticsHelper: AnalyticsHelper(analytics),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/bloons',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: MyHomePage(
            analyticsHelper: AnalyticsHelper(analytics),
            baseEntities: baseEntities,
            initialPageIndex: kBloonsIndex,
          ),
        ),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id']!;
              return _detailPage(
                state,
                SingleBloon(
                  bloonId: id,
                  analyticsHelper: AnalyticsHelper(analytics),
                ),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/bosses/:id',
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          return _detailPage(
            state,
            BossBloon(
              bossId: id,
              analyticsHelper: AnalyticsHelper(analytics),
            ),
          );
        },
      ),
      GoRoute(
        path: '/maps',
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: MyHomePage(
            analyticsHelper: AnalyticsHelper(analytics),
            baseEntities: baseEntities,
            initialPageIndex: kMapsIndex,
          ),
        ),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id']!;
              return _detailPage(
                state,
                SingleMap(
                  mapId: id,
                  analyticsHelper: AnalyticsHelper(analytics),
                ),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/favorites',
        builder: (context, state) => FavoriteScreen(
          analyticsHelper: AnalyticsHelper(analytics),
        ),
      ),
    ],
  );
}
