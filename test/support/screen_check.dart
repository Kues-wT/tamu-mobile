// Shared helpers for the readability checks: a fake server with made-up
// data, a phone-sized screen, and a list of every piece of text shown.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:tamu_mobile/api_service.dart';
import 'package:tamu_mobile/theme.dart';

/// Smallest text allowed, in logical pixels (older users).
const double kSmallestText = 14;

String day(int fromToday) => DateTime.now()
    .add(Duration(days: fromToday))
    .toIso8601String()
    .substring(0, 10);

/// Answers the app's requests from [routes] (path -> JSON body).
/// Unknown paths answer 404 so a missing route shows up in the test.
http.Client fakeServer(Map<String, Object> routes, {bool down = false}) =>
    MockClient((request) async {
      if (down) throw http.ClientException('Connection refused');
      final body = routes[request.url.path];
      if (body == null) return http.Response('{"detail":"Not Found"}', 404);
      return http.Response(jsonEncode(body), 200);
    });

/// Signs in [user] the way the app does at start-up, using a saved token.
Future<void> signIn(Map<String, dynamic> user) async {
  FlutterSecureStorage.setMockInitialValues({'tamu_access_token': 'test'});
  await http.runWithClient(
      ApiService.restoreSession, () => fakeServer({'/me': user}));
}

// Poppins cannot be downloaded inside a test, so its load error is ignored
// here; sizes and colours still come from the real theme.
ThemeData testTheme() {
  late ThemeData theme;
  runZonedGuarded(() => theme = buildTamuTheme(), (_, _) {});
  return theme;
}

/// Shows [screen] on a 360 x 800 phone (a common budget Android size).
Future<void> openScreen(
  WidgetTester tester,
  Widget screen,
  http.Client client, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
      theme: testTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: screen,
    ));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }, () => client);
}

/// Every piece of text on screen with its size, skipping icons and emoji art.
Map<String, double> textSizes(WidgetTester tester) {
  final sizes = <String, double>{};
  for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
    rich.text.visitChildren((span) {
      final text = span is TextSpan ? span.text : null;
      final style = span.style ?? rich.text.style;
      if (text != null &&
          RegExp('[A-Za-z0-9]').hasMatch(text) &&
          style?.fontFamily != 'MaterialIcons') {
        sizes[text] = min(sizes[text] ?? 99, style?.fontSize ?? 14);
      }
      return true;
    });
  }
  return sizes;
}

/// Text smaller than [kSmallestText] on screen now.
Map<String, double> smallText(WidgetTester tester) =>
    textSizes(tester)..removeWhere((_, size) => size >= kSmallestText);

/// WCAG contrast ratio between two solid colours.
double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

/// Scrolls the main list to the end, step by step, so lazily built parts
/// are laid out too. Returns any layout error seen on the way.
Future<Object?> scrollThrough(WidgetTester tester) async {
  final lists = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down);
  if (lists.evaluate().isEmpty) return tester.takeException();
  for (var i = 0; i < 12; i++) {
    await tester.drag(lists.last, const Offset(0, -300), warnIfMissed: false);
    await tester.pump();
    final error = tester.takeException();
    if (error != null) return describeLayoutError(error);
  }
  return null;
}

/// A layout error with the widget that caused it, for the test report.
Object describeLayoutError(Object error) {
  if (error is! FlutterError) return error;
  final where = error.diagnostics
      .map((d) => d.toString())
      .where((line) => line.contains('lib/') || line.contains('lib\\'))
      .take(2)
      .join(' | ');
  return '${error.message.split('\n').first} $where';
}
