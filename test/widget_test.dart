import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geeby/core/widgets/calm_animated_widgets.dart';

void main() {
  testWidgets('AnimatedAmountText formats EGP cleanly in Arabic & English',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: AnimatedAmountText(
            amount: 1250.5,
            style: TextStyle(fontSize: 20),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1,250.5 ج.م'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        supportedLocales: [Locale('ar'), Locale('en')],
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: AnimatedAmountText(
            amount: 1250.5,
            style: TextStyle(fontSize: 20),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('EGP 1,250.5'), findsOneWidget);
  });
}
