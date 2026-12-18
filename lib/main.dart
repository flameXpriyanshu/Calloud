import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/app_dependencies.dart';

/// App entry point: prepares saved settings and starts the dialer.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The bundled Poppins font's licence must ship with the app; it is listed under Settings > Open-source licenses.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Poppins'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  // A phone dialer is used upright, so the layout stays in portrait.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await SharedPreferences.getInstance();
  runApp(DialerApp(dependencies: AppDependencies.create(prefs)));
}
