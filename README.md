# RemoteWard – User Feedback Collection App (Flutter)

A Flutter app where the **device owner** signs in with Google, collects structured bug
feedback (user details, description, screenshots/videos) from users, stores it in a
**local SQL database**, and exports everything to **CSV in the Downloads folder** after
**biometric / device-PIN** verification.

| Requirement | How it's done |
|---|---|
| Clean, animated UI | Custom light theme, animated step progress, staggered field entrance, animated login backdrop, elastic success check, auto-redirect countdown |
| Google Sign-In (Firebase Auth) | `google_sign_in` → `GoogleAuthProvider.credential` → `FirebaseAuth.signInWithCredential` (`lib/data/services/auth_service.dart`) |
| Only the device owner can use it | The first Google account to sign in is registered as owner in SQLite; any other account is rejected and signed out |
| BLoC architecture | `flutter_bloc`: `AuthBloc`, `FeedbackBloc`, `ExportBloc` (events + immutable `Equatable` states). The visible screen is derived from `FeedbackBloc` state |
| Local SQL database | `sqflite` with `owner`, `feedback`, `media` tables (foreign key + cascade delete), transactional inserts (`lib/data/db/database_service.dart`) |
| Dedicated DB service layer | `DatabaseService` is the only class touching SQL; `FeedbackRepository` sits on top |
| Dependency injection | `get_it` service locator (`lib/core/di.dart`) |
| Scoped storage (Downloads, MediaStore) | Native `MethodChannel` (`MainActivity.kt`) writes to `MediaStore.Downloads` → `Download/RemoteWardFeedback/{media,exports}/` with no storage permission on Android 10+; legacy fallback for Android 9 and below |
| 5 screens in order | Google Login → User Details → Bug Description → Media Collection → Thank You (auto-redirects to User Details after 4s) |
| CSV export with biometric gate | `local_auth` (fingerprint / face / device PIN) → `csv` package → saved to `Download/RemoteWardFeedback/exports/` |
| CSV format | `Device Owner, User Details, Bug/Issue, User Device, Description and Media Links` |

## Project structure

```
lib/
  main.dart                       # Firebase init, DI, MultiBlocProvider, auth gate
  core/      di.dart, theme.dart
  data/
    models/feedback_entry.dart    # MediaItem, UserDetails, BugReport, FeedbackEntry, DeviceOwner
    db/database_service.dart      # sqflite schema + queries
    services/                     # auth, biometric, storage (MediaStore), export (CSV)
    repositories/feedback_repository.dart
  bloc/      auth/, feedback/, export/
  ui/
    screens/ login, user_details, bug_description, media, thank_you, feedback_flow, owner_panel
    widgets/common.dart
android/app/src/main/
  kotlin/com/sarath/feedback_app/MainActivity.kt   # FlutterFragmentActivity + MediaStore channel
  AndroidManifest.xml
test/export_service_test.dart     # CSV format test
```

## Setup and run

Requires Flutter 3.24+. A ready-to-install debug APK is attached to the GitHub release, so you can try the app without building it.

To build it yourself, connect your own Firebase project (the Firebase config files are not committed):

```bash
flutter pub get

# Creates lib/firebase_options.dart and android/app/google-services.json
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android --android-package-name=com.sarath.feedback_app
```

1. **Enable Google Sign-In:** Firebase console → Authentication → Sign-in method → Google → Enable.
2. **Add your debug SHA-1** (Google Sign-In on Android needs it):
   ```bash
   cd android && ./gradlew signingReport     # copy the SHA1 of the "debug" variant
   ```
   Firebase console → Project settings → your Android app → Add fingerprint → paste.

```bash
flutter run                 # on a phone with a fingerprint or screen lock set
flutter test                # CSV format test
flutter build apk --release
```

## Where files are saved

- Media: `Download/RemoteWardFeedback/media/fb_<timestamp>_<n>.<ext>`
- CSV:   `Download/RemoteWardFeedback/exports/feedback_export_<date>.csv`

Both are visible in the phone's Files app → Downloads.
