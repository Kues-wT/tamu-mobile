// Farmer screens (Home, My listings, Orders, Profile): readability checks
// for older farmers. Uses made-up data, so no server is needed.
//
// Run with:  flutter test test/farmer_screens_accessibility_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tamu_mobile/i18n.dart' show AppLanguage;
import 'package:tamu_mobile/screens/farmer_home_screen.dart';
import 'package:tamu_mobile/screens/farmer_listings_screen.dart';
import 'package:tamu_mobile/screens/orders_screen.dart';
import 'package:tamu_mobile/screens/profile_screen.dart';
import 'package:tamu_mobile/widgets/choice_pill.dart';

import 'support/screen_check.dart';

final _farmer = {
  'id': 1,
  'email': 'farmer@example.com',
  'full_name': 'Gundoh binti Majalin Lumandas',
  'role': 'farmer',
  'phone': '0123456789',
  'farm_name': 'Kebun Sayur Kampung Bundu Tuhan',
  'address': 'Jalan Tamu, Tamparuli',
  'latitude': 6.13,
  'longitude': 116.27,
};

Map<String, dynamic> _crop(int id, String name,
        {int stock = 12, String? from, String? until}) =>
    {
      'id': id,
      'name': name,
      'farmer_name': _farmer['full_name'],
      'farm_name': _farmer['farm_name'],
      'price_per_unit': 4.5,
      'stock_quantity': stock,
      'unit': 'kg',
      'category': 'vegetable',
      'available_from': from,
      'available_until': until,
      'owner_id': 1,
    };

Map<String, dynamic> _order(int id, String status,
        {String fulfilment = 'pickup',
        String payment = 'pay_on_handover',
        String paymentStatus = 'pending',
        String? cancelReason}) =>
    {
      'id': id,
      'product_id': 2,
      'buyer_id': 5,
      'buyer_name': 'Ahmad Faizal bin Abdul Rahman',
      'quantity': 3,
      'unit': 'kg',
      'total_price': 13.5,
      'status': status,
      'created_at': '${day(-1)}T06:30:00',
      'product_name': 'Sweet Potato Leaves (Pucuk Ubi)',
      'farmer_name': _farmer['full_name'],
      'fulfilment_method': fulfilment,
      'delivery_address': 'No. 12, Lorong Kenanga 3, Taman Tamparuli Jaya',
      'delivery_latitude': fulfilment == 'delivery' ? 6.12 : null,
      'delivery_longitude': fulfilment == 'delivery' ? 116.26 : null,
      'pickup_point': 'Tamu Tamparuli, stall 14',
      'payment_method': payment,
      'payment_status': paymentStatus,
      'cancel_reason': cancelReason,
      'cancelled_by': cancelReason == null ? null : 'buyer',
    };

final _orders = [
  _order(1, 'pending', fulfilment: 'delivery'),
  _order(2, 'confirmed', payment: 'online', paymentStatus: 'paid'),
  _order(3, 'ready'),
  _order(4, 'cancelled', cancelReason: 'Ordered the wrong amount'),
];

final _routes = <String, Object>{
  '/me': _farmer,
  '/me/badges': {
    'unread_notifications': 12,
    'pending_orders': 3,
    'open_requests': 2,
  },
  '/me/stats': {
    'listings': 3,
    'orders_placed': 0,
    'orders_received': 14,
    'completed_orders': 9,
    'member_since': '2026-09-01T00:00:00',
  },
  '/products/mine': [
    _crop(1, 'Pak Choy'),
    _crop(2, 'Sweet Potato Leaves (Pucuk Ubi)', stock: 0),
    _crop(3, 'Tuhau', from: day(5), until: day(20)),
    _crop(4, 'Bananas', from: day(-20), until: day(-2)),
  ],
  '/orders': _orders,
  '/reports/sales': {
    'farmer_name': _farmer['full_name'],
    'total_revenue': 12480.5,
    'total_orders': 14,
    'average_order_value': 891.46,
    'total_kg_sold': 220,
    'pending_revenue': 1350.0,
    'pending_orders': 3,
    'this_month_revenue': 2310.75,
    'this_month_orders': 5,
    'monthly': [
      for (final m in ['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'])
        {'label': m, 'revenue': 1500.0, 'orders': 2},
    ],
    'top_crops': [
      {
        'product_name': 'Pak Choy',
        'quantity': 90,
        'unit': 'kg',
        'revenue': 405.0,
        'orders': 6,
      },
    ],
  },
};

final _screens = <String, Widget Function()>{
  'Home': () => const FarmerHomeScreen(),
  'My listings': () => const FarmerListingsScreen(),
  'Orders': () => const OrdersScreen(),
  'Profile': () => const ProfileScreen(),
};

Future<void> _open(WidgetTester tester, String name,
    {double textScale = 1}) async {
  await signIn(_farmer);
  await openScreen(tester, _screens[name]!(), fakeServer(_routes),
      textScale: textScale);
}

void main() {
  tearDown(() => AppLanguage.malay.value = false);

  testWidgets('My listings title and filters start at the left edge in Malay',
      (tester) async {
    AppLanguage.malay.value = true;
    await _open(tester, 'My listings');
    expect(tester.getTopLeft(find.text('Jualan saya')).dx, lessThan(20));
    expect(tester.getTopLeft(find.byType(ChoicePill).first).dx, lessThan(20));
  });

  for (final name in _screens.keys) {
    group(name, () {
      testWidgets('no text is smaller than 14', (tester) async {
        await _open(tester, name);
        final small = smallText(tester);
        await scrollThrough(tester);
        small.addAll(smallText(tester));
        expect(small, isEmpty);
      });

      testWidgets('text contrast is at least 4.5 to 1', (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester, name);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });

      testWidgets('everything you can tap is at least 48 x 48',
          (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester, name);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        handle.dispose();
      });

      testWidgets('every button has a name for screen readers',
          (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester, name);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });

      for (final scale in [1.0, 1.5, 2.0]) {
        for (final malay in [false, true]) {
          testWidgets(
              'nothing overflows at ${scale}x phone text, '
              '${malay ? 'Malay' : 'English'}', (tester) async {
            AppLanguage.malay.value = malay;
            await _open(tester, name, textScale: scale);
            final error = tester.takeException();
            expect(error == null ? null : describeLayoutError(error), isNull);
            expect(await scrollThrough(tester), isNull);
          });
        }
      }
    });
  }
}
