# Hamsa (همسة) – pastel chat app

Flutter + Firebase chat app: friends by ID, 1:1 & group chat, audio/video calls, text "thoughts" on profiles,
GIPHY stickers, MyMemory translation, on-device Smart Reply, OCR scan & translate.

## 1. Create the platform folders
```bash
flutter create --org com.hamsa --project-name hamsa hamsa_app
# copy these into hamsa_app/, replacing existing files:
#   lib/  pubspec.yaml  test/  functions/  firebase/  firebase.json
cd hamsa_app && flutter pub get
```

## 2. Firebase
1. Create a Firebase project. Enable **Authentication → Email/Password**, **Firestore**, **Storage**, **Cloud Messaging**.
2. `dart pub global activate flutterfire_cli && flutterfire configure`
   (adds google-services.json / GoogleService-Info.plist; `Firebase.initializeApp()` in main.dart then just works).
3. Deploy rules, indexes and functions (functions need the **Blaze** plan):
```bash
npm i -g firebase-tools && firebase login
cd functions && npm install && cd ..
firebase deploy --only firestore:rules,firestore:indexes,storage,functions
```

## 3. Third-party keys (lib/core/constants.dart or --dart-define)
| Service | Where | Notes |
|---|---|---|
| GIPHY (stickers) | developers.giphy.com → Create an app → API key | free |
| ZEGOCLOUD (calls) | console.zegocloud.com → project → AppID + AppSign | free minutes |
| MyMemory (translation) | no key needed | optional email raises quota |

```bash
flutter run --dart-define=GIPHY_API_KEY=xxx --dart-define=ZEGO_APP_ID=123 --dart-define=ZEGO_APP_SIGN=xxx
```

## 4. Android settings
`android/app/build.gradle(.kts)`: `minSdk = 23`, `ndkVersion` as Flutter suggests.
`android/app/src/main/AndroidManifest.xml` (inside `<manifest>`):
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.BLUETOOTH"/>
<uses-permission android:name="android.permission.READ_PHONE_STATE"/>
```
iOS: add `NSCameraUsageDescription`, `NSMicrophoneUsageDescription`, `NSPhotoLibraryUsageDescription` to Info.plist.
Calls & ML Kit need a real device (not all emulators work).

## 5. Run tests
`flutter test`

## What's new in this version
* **Block / Unblock** (profile menu, friends list, chat menu) + *Blocked users* screen, enforced by Firestore/Storage rules and Cloud Functions.
* **Photo posts**, **comments** (author + author's friends), **red like button**.
* Because of the block rules, the `users` collection can no longer be listed; friend IDs are resolved through `userCodes/{code}`.
  **Redeploy rules, indexes and functions:** `firebase deploy --only firestore,storage,functions`.
* The first time you open the feed Firestore may print a link to create an index - the one in `firestore.indexes.json` covers it.

## Notes
* ML Kit Smart Reply supports **English only**; Arabic messages use the built-in rule-based suggestions.
* ML Kit OCR (Latin script) – Arabic printed text is not supported by ML Kit v2.
* If `flutter pub get` reports version conflicts, run `flutter pub upgrade --major-versions`.
