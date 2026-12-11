import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_management/screens/account_setup_screen.dart';
import 'package:stock_management/screens/home_screen.dart';
import 'package:stock_management/screens/profile_screen.dart';
import 'package:stock_management/screens/splash_screen.dart';

void main() {
  testWidgets('splash screen handles a tiny viewport without overflow', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(3, 3);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pump();

    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('account setup permits creating additional accounts', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AccountSetupScreen()));

    expect(find.text('CREATE ACCOUNT'), findsOneWidget);
    expect(
      find.text('Each account has separate inventory data.'),
      findsOneWidget,
    );
  });

  testWidgets('profile offers adding another account', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pump();

    expect(find.text('Currently signed in'), findsOneWidget);
    expect(find.text('Add Another Account'), findsOneWidget);
  });

  testWidgets('back from home asks for exit confirmation', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(find.text('Exit StockEase?'), findsOneWidget);
    expect(
      find.text('Are you sure you want to close the app?'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Exit StockEase?'), findsNothing);
  });

  testWidgets('home dashboard fits on a phone-sized screen', (tester) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1080, 2340);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.3)),
              child: const HomeScreen(),
            );
          },
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
