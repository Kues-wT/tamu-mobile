// Marketplace (FR3) readability checks for older users.
//
// Opens the real marketplace screen with made-up crops (no server needed) and
// checks text size, colour contrast, tap size, large phone text and Malay.
//
// Run with:  flutter test test/marketplace_accessibility_test.dart

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:tamu_mobile/i18n.dart' show AppLanguage;
import 'package:tamu_mobile/screens/buyer_home_screen.dart';
import 'package:tamu_mobile/theme.dart';

/// Smallest text allowed on this screen, in logical pixels.
const double kSmallestText = 14;

String _day(int fromToday) => DateTime.now()
    .add(Duration(days: fromToday))
    .toIso8601String()
    .substring(0, 10);

Map<String, dynamic> _crop(int id, String name,
        {int stock = 12, String? from, String? until, String? model}) =>
    {
      'id': id,
      'name': name,
      'farmer_name': 'Test Farmer',
      'farm_name': 'Kebun Ujian Kampung Tamparuli',
      'price_per_unit': 4.5,
      'stock_quantity': stock,
      'unit': 'kg',
      'category': 'vegetable',
      'available_from': from,
      'available_until': until,
      'owner_id': 1,
      'distance_km': 2.4,
      'model_key': model,
      'model_url': model == null ? null : '/models/$model.glb',
      'model_source': model == null ? null : 'catalogue',
    };

final _crops = [
  _crop(1, 'Pak Choy', model: 'pak_choy'),
  _crop(2, 'Sweet Potato Leaves (Pucuk Ubi)', stock: 0),
  _crop(3, 'Tuhau', from: _day(5), until: _day(20)),
  _crop(4, 'Bananas', from: _day(-20), until: _day(-2)),
];

// Poppins cannot be downloaded inside a test, so its load error is ignored
// here; sizes and colours still come from the real theme.
ThemeData _theme() {
  late ThemeData theme;
  runZonedGuarded(() => theme = buildTamuTheme(), (_, _) {});
  return theme;
}

Future<void> _open(WidgetTester tester,
    {double textScale = 1, bool serverDown = false}) async {
  // 360 x 800 is a common size for budget Android phones.
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final client = MockClient((request) async {
    if (serverDown) throw http.ClientException('Connection refused');
    final body = request.url.path.endsWith('/me/badges')
        ? {'unread_notifications': 3, 'pending_orders': 1, 'open_requests': 0}
        : _crops;
    return http.Response(jsonEncode(body), 200);
  });

  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
      theme: _theme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const BuyerHomeScreen(),
    ));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }, () => client);
}

/// Every piece of text on screen with its size, skipping icons and emoji art.
Map<String, double> _textSizes(WidgetTester tester) {
  final sizes = <String, double>{};
  for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
    rich.text.visitChildren((span) {
      final text = span is TextSpan ? span.text : null;
      final style = span.style ?? rich.text.style;
      if (text != null &&
          RegExp('[A-Za-z0-9]').hasMatch(text) &&
          style?.fontFamily != 'MaterialIcons') {
        sizes[text] = style?.fontSize ?? 14;
      }
      return true;
    });
  }
  return sizes;
}

/// Scrolls the crop list until [text] is showing (cards load as you scroll).
Future<void> _scrollTo(WidgetTester tester, String text) =>
    tester.scrollUntilVisible(find.text(text), 80,
        scrollable: find
            .descendant(
                of: find.byType(ListView), matching: find.byType(Scrollable))
            .first);

/// WCAG contrast ratio between two solid colours.
double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  tearDown(() => AppLanguage.malay.value = false);

  testWidgets('no text is smaller than 14', (tester) async {
    await _open(tester);
    expect(find.text('Pak Choy'), findsOneWidget);
    final small = _textSizes(tester)
      ..removeWhere((_, size) => size >= kSmallestText);
    expect(small, isEmpty);
  });

  testWidgets('text contrast is at least 4.5 to 1', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();

    // The check above skips text inside a tappable card, so work out the
    // status labels by hand: text colour against the pill behind it.
    for (final label in ['Available', 'Unavailable', 'Upcoming', 'Ended']) {
      await _scrollTo(tester, label);
      final text = find.text(label).first;
      final pill = tester.widget<Container>(
          find.ancestor(of: text, matching: find.byType(Container)).first);
      final back = (pill.decoration! as BoxDecoration).color!;
      final front = tester
          .widget<RichText>(find.descendant(
              of: text, matching: find.byType(RichText), matchRoot: true))
          .text
          .style!
          .color!;
      expect(_contrast(front, back), greaterThanOrEqualTo(4.5), reason: label);
    }
  });

  testWidgets('everything you can tap is at least 48 x 48', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('every button has a name for screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(find.bySemanticsLabel(RegExp('Notifications')), findsOneWidget);
    handle.dispose();
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    for (final malay in [false, true]) {
      testWidgets(
          'nothing overflows at ${scale}x phone text, '
          '${malay ? 'Malay' : 'English'}', (tester) async {
        AppLanguage.malay.value = malay;
        await _open(tester, textScale: scale);
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -400));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a long crop name is shown in full', (tester) async {
    await _open(tester);
    await _scrollTo(tester, 'Sweet Potato Leaves (Pucuk Ubi)');
    final name = tester.renderObject(find.descendant(
        of: find.text('Sweet Potato Leaves (Pucuk Ubi)'),
        matching: find.byType(RichText),
        matchRoot: true));
    expect((name as dynamic).didExceedMaxLines, isFalse);
  });

  testWidgets('when offline, the message is for users, not programmers',
      (tester) async {
    await _open(tester, serverDown: true);
    expect(find.textContaining('uvicorn'), findsNothing);
    expect(find.textContaining('ClientException'), findsNothing);
    expect(find.text('Try Again'), findsOneWidget);
  });

  testWidgets('tapping a category filters the crops', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Fruits'));
    await tester.pump();
    expect(find.text('Pak Choy'), findsNothing);
    expect(find.text('No produce found. Try another search or category.'),
        findsOneWidget);
    await tester.tap(find.text('All'));
    await tester.pump();
    expect(find.text('Pak Choy'), findsOneWidget);
  });
}
