import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/theme_controller.dart';
import 'features/forecast/forecast_controller.dart';
import 'data/models/city.dart';

class AfterGlowApp extends ConsumerStatefulWidget {
  const AfterGlowApp({super.key});

  @override
  ConsumerState<AfterGlowApp> createState() => _AfterGlowAppState();
}

class _AfterGlowAppState extends ConsumerState<AfterGlowApp>
    with WidgetsBindingObserver {
  bool _wasBackgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasBackgrounded = true;
    } else if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      _wasBackgrounded = false;
      for (final city in City.values) {
        final provider = forecastControllerProvider(city);
        if (ref.read(provider.exists)) {
          unawaited(ref.read(provider.notifier).onResume());
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(
      themeControllerProvider.select((value) => value.mode),
    );
    return MaterialApp.router(
      title: 'AfterGlow',
      restorationScopeId: 'afterglow',
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
