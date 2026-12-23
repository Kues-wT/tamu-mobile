// Admin website: suspending an account asks for a reason.
//
// Run with:  flutter test test/admin_suspend_test.dart

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:tamu_mobile/admin/users_page.dart';

/// Opens User Management with one buyer, against a fake server, and returns
/// the bodies sent to /suspend.
Future<List<Object?>> _withUsersPage(
  WidgetTester tester,
  Future<void> Function() steps, {
  String? reason,
}) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final sent = <Object?>[];
  final user = {
    'id': 7,
    'email': 'ali@example.com',
    'full_name': 'Ali',
    'display_name': 'Ali',
    'role': 'buyer',
    'status': reason == null ? 'active' : 'suspended',
    'suspended_reason': reason,
    'created_at': '2026-12-01T08:00:00',
    'listings': 0,
    'orders': 0,
  };
  final server = MockClient((request) async {
    if (request.url.path.endsWith('/suspend')) {
      sent.add(jsonDecode(request.body));
      return http.Response(jsonEncode(user), 200);
    }
    return http.Response(jsonEncode([user]), 200);
  });
  await http.runWithClient(() async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: UsersPage())),
    );
    await tester.pumpAndSettle();
    await steps();
  }, () => server);
  return sent;
}

void main() {
  final confirm = find.widgetWithText(FilledButton, 'Suspend');

  testWidgets('an empty reason is blocked', (tester) async {
    final sent = await _withUsersPage(tester, () async {
      await tester.tap(find.widgetWithText(TextButton, 'Suspend'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Reason'), '  ');
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.text('Please give a reason'), findsOneWidget);
    });
    expect(sent, isEmpty);
  });

  testWidgets('the reason is sent to the server', (tester) async {
    final sent = await _withUsersPage(tester, () async {
      await tester.tap(find.widgetWithText(TextButton, 'Suspend'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Reason'),
        ' Fake orders ',
      );
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.text('Ali is suspended.'), findsOneWidget);
    });
    expect(sent, [
      {'reason': 'Fake orders'},
    ]);
  });

  testWidgets('View shows why an account is suspended', (tester) async {
    await _withUsersPage(tester, reason: 'Fake orders', () async {
      await tester.tap(find.widgetWithText(TextButton, 'View'));
      await tester.pumpAndSettle();
      expect(find.text('Fake orders'), findsOneWidget);
    });
  });
}
