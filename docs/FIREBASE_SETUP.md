# Firebase Cloud Messaging Setup

The starter app demonstrates reminders in-app without Firebase so it stays runnable immediately. Use this guide when you want real push notifications while the app is closed.

## 1. Create Firebase project

Create a Firebase project and register Android and iOS apps using the package/bundle id generated for your project.

## 2. Configure FlutterFire

From the Flutter project root:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
flutter pub add firebase_core firebase_messaging
```

This generates `firebase_options.dart` and applies platform configuration.

## 3. App startup

Initialize Firebase before `runApp`, request notification permission, obtain the FCM token, and listen for token refresh. After the user signs in, upsert the token into Supabase `device_tokens` with the current user's id and platform.

Do not store FCM tokens only once: they can rotate.

## 4. iOS

On macOS/Xcode, enable Push Notifications and the appropriate Background Modes for remote notifications. Upload/configure an APNs authentication key in Firebase.

## 5. Backend sender

The included `supabase/functions/check-expiring-policies/index.ts` uses the FCM HTTP v1 API and sends to active tokens found in `device_tokens`.

## 6. Testing

1. Use a physical device for final push testing.
2. Add a policy with expiry exactly 10 days from today.
3. Add the device FCM token to `device_tokens`.
4. Invoke the Edge Function manually.
5. Confirm one notification history row and one received push.
6. Invoke it again and confirm the unique constraint prevents a duplicate 10-day history row.
