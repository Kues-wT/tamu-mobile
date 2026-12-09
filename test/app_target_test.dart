// Each TAMU site is for its own users (FR1).
//
// Run with:  flutter test test/app_target_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tamu_mobile/app_target.dart';
import 'package:tamu_mobile/screens/login_screen.dart';

void main() {
  group('admin website', () {
    test('lets admins in', () {
      expect(wrongPortalMessage('admin', adminPortal: true), isNull);
    });

    test('turns farmers and buyers away to the app', () {
      for (final role in ['farmer', 'buyer']) {
        expect(wrongPortalMessage(role, adminPortal: true),
            contains('please use the TAMU app'));
      }
    });
  });

  group('farmer and buyer app', () {
    test('lets farmers and buyers in', () {
      expect(wrongPortalMessage('farmer', adminPortal: false), isNull);
      expect(wrongPortalMessage('buyer', adminPortal: false), isNull);
    });

    test('sends admins to the admin website', () {
      expect(wrongPortalMessage('admin', adminPortal: false),
          contains('admin website'));
    });
  });

  test('this test build is the farmer and buyer app', () {
    expect(kAdminPortal, isFalse);
  });

  testWidgets('sign-in page shows why a saved login was signed out',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: LoginScreen(
          notice: 'Admin accounts sign in on the TAMU admin website.'),
    ));
    expect(find.text('Admin accounts sign in on the TAMU admin website.'),
        findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });
}
