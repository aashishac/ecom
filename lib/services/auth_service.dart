import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ✅ FIX: ADD serverClientId (THIS IS THE ROOT FIX)
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId:
        '449680673384-pmh66jvgpqn18gsr0r2j9i92ff54nv4a.apps.googleusercontent.com',
  );

  // ─── GETTERS ─────────────────────────────────────────

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ─── LOGIN ───────────────────────────────────────────

  Future<User?> loginWithEmail(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return result.user;
  }

  // ─── REGISTER ────────────────────────────────────────

  Future<User?> registerWithEmail(String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return result.user;
  }

  // ─── GOOGLE SIGN-IN (FIXED) ──────────────────────────

  Future<User?> signInWithGoogle() async {
    try {
      await _googleSignIn.signOut(); // force picker

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) return null; // cancelled

      final googleAuth = await googleUser.authentication;

      // 🔍 DEBUG (keep temporarily)
      print("🔑 idToken: ${googleAuth.idToken}");
      print("🔑 accessToken: ${googleAuth.accessToken}");
      print("🔧 serverClientId: ${_googleSignIn.serverClientId}");

      if (googleAuth.idToken == null) {
        throw FirebaseAuthException(
          code: 'no-id-token',
          message: 'Google Sign-In failed: no ID token received.',
        );
      }

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await _auth.signInWithCredential(credential);

      return result.user;
    } catch (e) {
      print("❌ Google Sign-In Firebase error: $e");
      rethrow;
    }
  }

  // ─── RESET PASSWORD ──────────────────────────────────

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // ─── LOGOUT ──────────────────────────────────────────

  Future<void> signOut() async {
    await _auth.signOut();
    if (await _googleSignIn.isSignedIn()) {
      await _googleSignIn.signOut();
      await _googleSignIn.disconnect();
    }
  }

  // ─── ERROR HANDLER ───────────────────────────────────

  static String friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-credential':
        return 'Invalid credentials. Please check and try again.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'account-exists-with-different-credential':
        return 'Account exists with a different sign-in method.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'no-id-token':
        return 'Google Sign-In failed: no ID token received.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
