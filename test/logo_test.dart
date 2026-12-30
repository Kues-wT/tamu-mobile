// The real TAMU logo and the admin website's split sign-in page.
//
// Run with:  flutter test test/logo_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tamu_mobile/screens/login_screen.dart';
import 'package:tamu_mobile/theme.dart';
import 'package:tamu_mobile/widgets/auth_widgets.dart';
import 'package:tamu_mobile/widgets/tamu_logo.dart';

Future<void> _open(WidgetTester tester, Size size,
    {required bool admin}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
      theme: buildTamuTheme(), home: LoginScreen(adminPortal: admin)));
}

void main() {
  testWidgets('admin website on a computer: logo left, form right',
      (tester) async {
    await _open(tester, const Size(1366, 768), admin: true);
    expect(tester.takeException(), isNull);
    expect(tester.getCenter(find.byType(TamuLogo)).dx, lessThan(683));
    expect(tester.getTopLeft(find.byType(AuthField).first).dx,
        greaterThan(683));
    expect(find.text('Create account'), findsNothing);
  });

  testWidgets('admin website keeps what was typed when the window narrows',
      (tester) async {
    await _open(tester, const Size(1366, 768), admin: true);
    await tester.enterText(find.byType(TextFormField).first, 'a@b.my');
    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(AuthBrandRow), findsOneWidget);
    expect(find.text('a@b.my'), findsOneWidget);
    // Still focused, so the admin can carry on typing.
    expect(tester.testTextInput.hasAnyClients, isTrue);
  });

  testWidgets('admin website shows sign-in errors on the form side',
      (tester) async {
    await _open(tester, const Size(1366, 768), admin: true);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    final message = find.text('Please enter your email and password');
    expect(tester.getTopLeft(message).dx, greaterThan(683));
  });

  testWidgets('small phone with large text does not overflow',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, const Size(320, 640), admin: false);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin website fits a short window with large text',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, const Size(900, 420), admin: true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the app stays in one column, with the logo on top',
      (tester) async {
    await _open(tester, const Size(1366, 768), admin: false);
    expect(find.byType(AuthBrandRow), findsOneWidget);
    expect(find.byType(TamuLogo), findsOneWidget);
    expect(tester.getBottomLeft(find.byType(TamuLogo)).dy,
        lessThan(tester.getTopLeft(find.byType(AuthField).first).dy));
  });
}
