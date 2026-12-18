# Design choices, challenges and improvements

**Candidate:** Ragala Sarath Sundar · **Assignment:** Flutter User Feedback Application (RemoteWard)

## 1. Architecture

**Layers:** UI → BLoC → Repository → Services (DB, Storage, Auth, Biometric, Export).

- **BLoC (flutter_bloc).** Three focused blocs instead of one large one:
  - `AuthBloc`: Google sign-in, device-owner check, sign-out.
  - `FeedbackBloc`: the whole 4-screen collection flow. The current screen is a value in its state
    (`FeedbackStep`), so screens never push or pop routes themselves. Back navigation, submit,
    errors and the thank-you redirect are all events, which keeps the flow predictable and easy to test.
  - `ExportBloc`: biometric gate → read DB → write CSV, with explicit `authenticating / exporting / success / failure` states.
- **States are immutable and `Equatable`**, so widgets rebuild only when something they use actually changes.
- **Dependency injection with get_it.** Services are registered once as lazy singletons. Blocs receive them
  through their constructors, so they can be unit-tested with fakes.
- **A dedicated database service.** `DatabaseService` is the only class that writes SQL.
  `FeedbackRepository` coordinates the DB with file storage, so blocs never see SQL or file paths logic.

## 2. Data model (sqflite)

- `owner(uid PK, email, name, registered_at)`: exactly one row, the device owner.
- `feedback(id, owner_email, user_name, user_email, user_contact, bug_title, bug_description, bug_severity, user_device, created_at)`
- `media(id, feedback_id FK → feedback ON DELETE CASCADE, path, uri, type)`

Feedback and its media rows are inserted in **one transaction**, so a crash can never leave a half-saved report.
Foreign keys are enforced (`PRAGMA foreign_keys = ON`).

## 3. Security decisions

- **Device-owner lock.** The first Google account to sign in becomes the owner. Any other account is signed
  out immediately with a clear message. This enforces "only the authenticated device owner can use the app".
- **Export gated by `local_auth`** with `biometricOnly: false`, so a phone without fingerprint hardware can
  still use its PIN or pattern. `sensitiveTransaction` and `stickyAuth` are on. If the device has no screen
  lock at all, export is refused instead of silently allowed.
- **No broad storage permission.** On Android 10+ files are written through MediaStore. On Android 9 and below,
  `WRITE_EXTERNAL_STORAGE` is declared with `maxSdkVersion=28` only.
- **Input validation** on email, phone, minimum description length and file count (maximum 6 per report).

## 4. Scoped storage

I wrote a small native `MethodChannel` in `MainActivity.kt` instead of depending on a third-party package,
so the behaviour is explicit:
`MediaStore.Downloads` + `RELATIVE_PATH = Download/RemoteWardFeedback/<sub>` + the `IS_PENDING` flag while
writing. Media are copied there at submit time, and their saved location plus `content://` URI are stored in
SQLite and written into the CSV's "Description and Media Links" column.

## 5. UI/UX

A light, minimal style inspired by modern apps on Mobbin: one violet accent, large clear headings and a
3-segment progress bar. Small, purposeful animations:

- The login backdrop drifts slowly.
- Fields fade and slide in, staggered.
- Steps change with a slide and fade.
- Media thumbnails pop in.
- The success check uses an elastic scale.
- A visible countdown runs before the automatic return to User Details.

The user's device is auto-filled (`device_info_plus`) to save typing, but it can be edited.

## 6. Challenges

- **Google Sign-In on Android requires the SHA-1 fingerprint** registered in Firebase. I documented the
  exact steps in the README because this is the most common setup failure.
- **`local_auth` needs `FlutterFragmentActivity`.** Handled in `MainActivity.kt`.
- **Writing into public Downloads across Android versions.** MediaStore on Android 10+ and a legacy path on
  older versions, behind one Dart API (`StorageService.saveToDownloads`).
- **CSV cells that span several lines** (user details, media list) need correct quoting and CRLF line endings
  to open properly in Excel and Google Sheets. The file also gets a UTF-8 BOM for non-English names.

## 7. Improvements with more time

- Encrypt the SQLite database (SQLCipher) and store an encryption key in the Android Keystore.
- Optional cloud sync (Firestore and Storage) with an offline-first queue.
- Video thumbnails and compression before saving. Annotate screenshots (draw or blur sensitive data).
- Share the exported CSV straight to email or Drive. Filter and search in the owner panel.
- BLoC unit tests with `bloc_test` and mocks for every event path, integration tests with `patrol`,
  and CI on GitHub Actions.
- Ownership transfer or reset, protected by biometrics.
