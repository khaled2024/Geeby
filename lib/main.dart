import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/database/geeby_database.dart';
import 'core/parser/egypt_transaction_parser.dart';
import 'core/platform/ingestion_bridge.dart';
import 'core/theme/geeby_theme.dart';
import 'features/dashboard/home_shell.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/security/security_backup_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/transactions/cubit/geeby_cubit.dart';
import 'features/transactions/cubit/geeby_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  EgyptTransactionParser parser;
  try {
    final rulesJson =
        await rootBundle.loadString('assets/rules/egypt_parser_rules.json');
    parser = EgyptTransactionParser.fromRulesJson(rulesJson);
  } catch (_) {
    parser = EgyptTransactionParser();
  }

  final database = GeebyDatabase();
  final bridge = PlatformIngestionBridge();

  runApp(
    BlocProvider(
      create: (_) => GeebyCubit(
        database: database,
        parser: parser,
        bridge: bridge,
      )..initialize(),
      child: const GeebyApp(),
    ),
  );
}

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
