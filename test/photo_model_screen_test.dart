// FR4: the "3D view from photos" capture screen.
//
// Run with:  flutter test test/photo_model_screen_test.dart

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_test/flutter_test.dart';

import 'package:tamu_mobile/i18n.dart';
import 'package:tamu_mobile/screens/photo_model_screen.dart';

void main() {
  tearDown(() => AppLanguage.malay.value = false);

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PhotoModelScreen()));
  }

  testWidgets('asks for a front and a back photo only', (tester) async {
    await open(tester);
    expect(find.text('1. Front'), findsOneWidget);
    expect(find.text('2. Back'), findsOneWidget);
    expect(find.textContaining('Right side'), findsNothing);
    expect(find.textContaining('Left side'), findsNothing);
    expect(find.text('Take 2 more photo(s)'), findsOneWidget);
  });

  testWidgets('the save button waits for both photos', (tester) async {
    await open(tester);
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('shows how to frame the photo', (tester) async {
    await open(tester);
    expect(find.text('How to take a good photo'), findsOneWidget);
    expect(find.text('Crop in the middle of the photo'), findsOneWidget);
    expect(find.text('All of the crop in view, not cut off'), findsOneWidget);
    expect(find.text('Nothing else next to it'), findsOneWidget);
  });

  test('the new photo guide has Malay text', () {
    AppLanguage.malay.value = true;
    expect(tr('How to take a good photo'), 'Cara mengambil gambar yang baik');
    expect(tr('Crop in the middle of the photo'), 'Tanaman di tengah gambar');
    expect(tr('Walk around the crop until you are behind it.'),
        'Berjalan mengelilingi tanaman sehingga anda berada di belakangnya.');
    expect(tr('Take 2 photos of your crop'), 'Ambil 2 gambar tanaman anda');
    expect(tr('Take 1 more photo(s)'), 'Ambil 1 gambar lagi');
  });
}
