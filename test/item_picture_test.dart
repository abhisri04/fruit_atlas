import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fruit_atlas/services/item_photos.dart';
import 'package:fruit_atlas/services/log_photo_service.dart';
import 'package:fruit_atlas/widgets/item_picture.dart';

// A 1x1 transparent PNG.
final _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  setUp(() {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({});
    LogPhotoService.resetCache();
    ItemPhotos.resetForTest();
  });

  Widget host(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  testWidgets('shows the icon until you add your own photo', (tester) async {
    await tester.pumpWidget(
      host(
        const ItemPicture(
          reference: 'nut:nut_cashew',
          fallback: Icon(Icons.spa, key: ValueKey('fallback')),
        ),
      ),
    );
    await settle(tester);
    expect(find.byKey(const ValueKey('fallback')), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    await tester.runAsync(
      () => LogPhotoService.setPhoto('nut:nut_cashew', _png),
    );
    await settle(tester);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('a hero with your photo says it is yours', (tester) async {
    await tester.runAsync(() => LogPhotoService.setPhoto('bird:bird_x', _png));
    await tester.pumpWidget(
      host(
        const SizedBox(
          width: 300,
          child: ItemPicture.hero(
            reference: 'bird:bird_x',
            photoId: 'bird_x',
            fallback: Icon(Icons.flutter_dash),
          ),
        ),
      ),
    );
    await settle(tester);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Your photo'), findsOneWidget);
  });
}
