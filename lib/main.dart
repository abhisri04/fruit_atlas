import 'package:flutter/material.dart';

import 'app/app.dart';
import 'screens/garden/garden_sheets.dart';
import 'services/analytics.dart';
import 'services/firebase_setup.dart';
import 'services/jar_sync.dart';

// Kept for the app's lifetime.
// ignore: unused_element
AppLifecycleListener? _lifecycle;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupFirebase();
  // Reads the saved consent; nothing is sent until the person says yes.
  await Analytics.init();
  // Back up a signed-in person's jar whenever they leave the app.
  _lifecycle = AppLifecycleListener(onHide: () => JarSync.push().ignore());
  runApp(const FruitAtlasApp());
  // Warm up catalogues used by Garden & Plants so it opens straight away.
  GardenCatalogue.raw().ignore();
  GardenCatalogue.ways().ignore();
  GardenCatalogue.plantsChallenge().ignore();
}
