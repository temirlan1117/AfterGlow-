import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/forecast/forecast_screen.dart';
import '../../features/forecast/evening_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/trips/trips_screen.dart';
import '../../features/trips/trip_form_screen.dart';
import '../../features/trips/trip_details_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/forecast',
    restorationScopeId: 'router',
    routes: [
      GoRoute(
        path: '/trips/new',
        builder: (context, state) => TripFormScreen(
          key: ValueKey(state.uri.toString()),
          cityCode: state.uri.queryParameters['city'] ?? '',
          date: state.uri.queryParameters['date'] ?? '',
        ),
      ),
      GoRoute(
        path: '/trips/:id/edit',
        builder: (context, state) => TripFormScreen(
          key: ValueKey(state.uri.toString()),
          tripId: int.tryParse(state.pathParameters['id']!) ?? -1,
        ),
      ),
      StatefulShellRoute.indexedStack(
        restorationScopeId: 'tabs',
        pageBuilder: (context, state, shell) => MaterialPage<void>(
          key: state.pageKey,
          restorationId: 'tabs_page',
          child: _TabScaffold(shell: shell),
        ),
        branches: [
          StatefulShellBranch(
            restorationScopeId: 'forecast_tab',
            routes: [
              GoRoute(
                path: '/forecast',
                builder: (context, state) => const ForecastScreen(),
                routes: [
                  GoRoute(
                    path: ':city/:date',
                    builder: (context, state) => EveningScreen(
                      cityCode: state.pathParameters['city']!,
                      date: state.pathParameters['date']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            restorationScopeId: 'trips_tab',
            routes: [
              GoRoute(
                path: '/trips',
                builder: (context, state) => const TripsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => TripDetailsScreen(
                      id: int.tryParse(state.pathParameters['id']!) ?? -1,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            restorationScopeId: 'settings_tab',
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'appearance',
                    builder: (context, state) => const AppearanceScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _TabScaffold extends StatelessWidget {
  const _TabScaffold({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) => shell.goBranch(index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wb_twilight_outlined),
            selectedIcon: Icon(Icons.wb_twilight),
            label: 'Прогноз',
          ),
          NavigationDestination(
            icon: Icon(Icons.photo_camera_outlined),
            selectedIcon: Icon(Icons.photo_camera),
            label: 'Мои выезды',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Настройки',
          ),
        ],
      ),
    );
  }
}
