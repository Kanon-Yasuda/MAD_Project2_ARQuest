import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'analytics_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final AnalyticsService _analytics = AnalyticsService();

  static Future<void>? _googleInitialization;

  // Current user
  User? get currentUser => _auth.currentUser;

  // Authentication state
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign up
  Future<UserCredential> signUp(String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await _analytics.logSignUp('email');

    return result;
  }

  // Sign in
  Future<UserCredential> signIn(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await _analytics.logLogin('email');

    return result;
  }

  // Initialize Google Sign-In
  Future<void> initializeGoogleSignIn() async {
    await (_googleInitialization ??= _googleSignIn.initialize());
  }

  // Google sign in
  Future<UserCredential> signInWithGoogle() async {
    await initializeGoogleSignIn();

    final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();

    final GoogleSignInAuthentication googleAuth = googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    final result = await _auth.signInWithCredential(credential);

    if (result.additionalUserInfo?.isNewUser == true) {
      await _analytics.logSignUp('google');
    }

    await _analytics.logLogin('google');

    return result;
  }

  // Sign out
  Future<void> signOut() async {
    final isGoogleUser =
        _auth.currentUser?.providerData.any(
          (provider) => provider.providerId == 'google.com',
        ) ??
        false;

    await _auth.signOut();

    if (isGoogleUser) {
      await initializeGoogleSignIn();
      await _googleSignIn.signOut();
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }
}
