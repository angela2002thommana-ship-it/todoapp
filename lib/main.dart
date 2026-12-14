import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'theme/app_theme_controller.dart';
import 'app.dart';
import 'firebase_options.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Debug App Check providers for local Android and Chrome testing.
  // Never use debug providers in production builds.
  if (kDebugMode) {
    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: const AndroidDebugProvider(),
        providerWeb: WebDebugProvider(
          debugToken: '91253bb5-e828-4f84-93d0-ae4705edd52f',
        ),
      );
      debugPrint('Firebase App Check debug provider initialized.');
    } catch (error, stackTrace) {
      debugPrint('App Check initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  try {
    await NotificationService.instance.initialize();
  } catch (error) {
    debugPrint('Notification initialization failed: $error');
  }
  await AppThemeController.instance.load();
  runApp(const TodoApp());
}
