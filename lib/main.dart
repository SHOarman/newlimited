import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:go_router/go_router.dart';
import 'firebase_options.dart';
import 'package:limlit_new/app/app.dart';
import 'package:limlit_new/app/di.dart';
import 'package:limlit_new/app/router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep decoded bitmaps (including .heic) in RAM across scrolls so Android
  // does not re-decode via IMediaMetadataRetriever on every scroll back.
  PaintingBinding.instance.imageCache.maximumSize = 250;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 120 << 20; // 120 MB

  // Reduce VisibilityDetector main-thread layout checks while scrolling.
  VisibilityDetectorController.instance.updateInterval =
      const Duration(milliseconds: 250);

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  if (!kIsWeb) {
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } else {
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      print("❌ Uncaught Flutter Error: ${details.exception}");
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      print("❌ Uncaught Async Platform Error: $error");
      return true;
    };
  }

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: Colors.white,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Color(0xfff50083), size: 48),
                const SizedBox(height: 16),
                const Text(
                  "Something went wrong",
                  style: TextStyle(
                    fontSize: 18, 
                    fontWeight: FontWeight.bold, 
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  details.exception.toString(),
                  style: const TextStyle(
                    color: Colors.grey, 
                    fontSize: 12,
                    decoration: TextDecoration.none,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  };

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  GoRouter.optionURLReflectsImperativeAPIs = true;
  await setupDI();
  appGoToRoute = AppRoutes.router.go;
  runApp(
    const MyApp(),
  );
}

