// TEMPLATE ONLY.
//
// Run `flutterfire configure` from this Flutter project root. FlutterFire CLI
// will replace this file with project-specific FirebaseOptions for Android/iOS.
// Keeping this template allows the rest of InsureDrive to compile before a
// Firebase project is connected; NotificationService catches this setup error
// and leaves push notifications unavailable without breaking the app.

import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  static FirebaseOptions get currentPlatform => throw StateError(
        'Firebase is not configured. Run flutterfire configure to generate '
        'lib/firebase_options.dart for your Firebase project.',
      );
}
