import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:geeby/app/cubit/geeby_cubit.dart';
import 'package:geeby/app/cubit/geeby_state.dart';
import 'package:geeby/app/shell/home_shell.dart';
import 'package:geeby/core/theme/geeby_theme.dart';
import 'package:geeby/features/onboarding/onboarding_screen.dart';
import 'package:geeby/features/onboarding/splash_screen.dart';
import 'package:geeby/features/settings/security/security_backup_screen.dart';

class GeebyApp extends StatefulWidget {
  const GeebyApp({super.key});

  @override
  State<GeebyApp> createState() => _GeebyAppState();
}

class _GeebyAppState extends State<GeebyApp> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GeebyCubit, GeebyState>(
      buildWhen: (prev, curr) =>
          prev.themeMode != curr.themeMode ||
          prev.fontFamily != curr.fontFamily ||
          prev.localeCode != curr.localeCode ||
          prev.onboardingCompleted != curr.onboardingCompleted ||
          prev.isAppLocked != curr.isAppLocked,
      builder: (context, state) {
        final Widget nextScreen = state.isAppLocked
            ? const BiometricLockGate()
            : state.onboardingCompleted
                ? const HomeShell()
                : const OnboardingScreen();

        return MaterialApp(
          title: 'جَيْبي',
          debugShowCheckedModeBanner: false,
          locale: state.localeCode == 'en'
              ? const Locale('en', 'US')
              : const Locale('ar', 'EG'),
          supportedLocales: const [
            Locale('ar', 'EG'),
            Locale('en', 'US'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: GeebyTheme.light(font: state.fontFamily),
          darkTheme: GeebyTheme.dark(font: state.fontFamily),
          themeMode: state.themeMode,
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 520),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.97, end: 1.0).animate(anim),
                child: child,
              ),
            ),
            child: _showSplash
                ? GeebySplashScreen(
                    key: const ValueKey('splash'),
                    onFinished: () => setState(() => _showSplash = false),
                  )
                : KeyedSubtree(
                    key: ValueKey(
                      '${state.isAppLocked}_${state.onboardingCompleted}',
                    ),
                    child: nextScreen,
                  ),
          ),
        );
      },
    );
  }
}
