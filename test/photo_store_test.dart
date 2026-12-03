import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/services/jar_sync.dart';
import 'package:fruit_atlas/services/log_photo_service.dart';
import 'package:fruit_atlas/services/photo_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('photos');
    LogPhotoService.resetCache();
  });

  tearDown(() async {
    PhotoStore.backend = const PrefsPhotoBackend();
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  final bytes = Uint8List.fromList([1, 2, 3, 250]);

  test('on phones, photos are files and settings stay small', () async {
    SharedPreferences.setMockInitialValues({});
    PhotoStore.backend = FilePhotoBackend(dir);
    await LogPhotoService.setPhoto('bird:bird_peacock', bytes);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where(PhotoStore.isPhotoKey), isEmpty);
    expect(await dir.list().length, 1);
    LogPhotoService.resetCache();
    expect(await LogPhotoService.photo('bird:bird_peacock'), bytes);
    await LogPhotoService.remove('bird:bird_peacock');
    expect(await dir.list().length, 0);
  });

  test('photos saved by older versions move into files once', () async {
    SharedPreferences.setMockInitialValues({
      'log_photo_v1_nut:nut_cashew': base64Encode(bytes),
      'trip_photo_photo_1': base64Encode(bytes),
      'my_garden_photo_p1': 'not base64 !!',
      'completed_nut_ids': ['nut_cashew'],
    });
    PhotoStore.backend = FilePhotoBackend(dir);
    expect(await PhotoStore.moveOutOfSettings(), 2);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('log_photo_v1_nut:nut_cashew'), isNull);
    expect(prefs.getString('trip_photo_photo_1'), isNull);
    // Unreadable data is left alone rather than lost.
    expect(prefs.getString('my_garden_photo_p1'), isNotNull);
    expect(prefs.getStringList('completed_nut_ids'), ['nut_cashew']);
    expect(await PhotoStore.read('trip_photo_photo_1'), bytes);
    expect(await PhotoStore.moveOutOfSettings(), 0);
  });

  test('no kind of photo is ever copied to the cloud backup', () {
    for (final prefix in PhotoStore.prefixes) {
      expect(JarSync.isSynced('${prefix}x'), isFalse, reason: prefix);
    }
    expect(JarSync.isSynced('completed_trip_ids'), isTrue);
  });
}
