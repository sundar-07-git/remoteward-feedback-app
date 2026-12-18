import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../db/database_service.dart';
import '../models/feedback_entry.dart';

class AuthFailure implements Exception {
  final String message;
  AuthFailure(this.message);
  @override
  String toString() => message;
}

/// Google Sign-In through Firebase Authentication.
///
/// "Device owner" rule: the first Google account that signs in on this device
/// is registered as the owner in SQLite. Any other account is rejected and
/// signed out, so only the owner can collect and export feedback.
class AuthService {
  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  final DatabaseService _db;

  AuthService(this._db, {FirebaseAuth? auth, GoogleSignIn? google})
      : _auth = auth ?? FirebaseAuth.instance,
        _google = google ?? GoogleSignIn(scopes: const ['email']);

  Future<DeviceOwner?> currentOwner() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final owner = await _db.getOwner();
    if (owner == null || owner.uid != user.uid) return null;
    return owner;
  }

  Future<DeviceOwner> signInWithGoogle() async {
    final account = await _google.signIn();
    if (account == null) throw AuthFailure('Sign-in was cancelled.');

    final tokens = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: tokens.accessToken,
      idToken: tokens.idToken,
    );

    final UserCredential result;
    try {
      result = await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(e.message ?? 'Firebase sign-in failed (${e.code}).');
    }
    final user = result.user!;
    final signedIn = DeviceOwner(
      uid: user.uid,
      email: user.email ?? account.email,
      name: user.displayName ?? account.displayName ?? 'Owner',
    );

    final existing = await _db.getOwner();
    if (existing == null) {
      await _db.registerOwner(signedIn);
      return signedIn;
    }
    if (existing.uid != signedIn.uid) {
      await signOut();
      throw AuthFailure(
          'This device belongs to ${existing.email}. Only the device owner can use this app.');
    }
    return existing;
  }

  Future<void> signOut() async {
    await _google.signOut();
    await _auth.signOut();
  }
}
