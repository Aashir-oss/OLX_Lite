import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_model.dart';
class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  String? lastVerificationId;

  static bool isEmailInput(String input) {
    return input.contains('@');
  }

  static bool isPhoneInput(String input) {
    final String digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    return !input.contains('@') && digits.length >= 10;
  }

  /// 03001234567 -> +923001234567, for Firebase Phone Auth.
  static String normalizePhone(String input) {
    String digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('92')) {
      return '+$digits';
    }
    if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return '+92$digits';
  }

  Future<UserModel?> getCurrentUserModel() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      return null;
    }
    final DocumentSnapshot<Map<String, dynamic>> doc =
        await _db.collection('users').doc(user.uid).get();
    if (!doc.exists) {
      return null;
    }
    return UserModel.fromDoc(doc);
  }

  /// Background Firestore check after login. Loads the user
  /// doc from Firestore users. Called without await, so login
  /// never waits for it and never shows a verification screen.
  Future<void> verifyCredentialsInBackground() async {
    try {
      await getCurrentUserModel();
    } catch (_) {
      // Ignore: Firebase Auth already verified the credentials.
    }
  }

  Future<void> _saveNewUser({
    required User user,
    required String name,
    required String phone,
    required String city,
  }) async {
    final DateTime now = DateTime.now();
    final UserModel userModel = UserModel(
      uid: user.uid,
      name: name,
      email: user.email ?? '',
      phone: phone,
      city: city,
      photoUrl: user.photoURL ?? '',
      createdAt: now,
      memberSince: now,
      totalAds: 0,
      soldCount: 0,
      rating: 0,
      isBestSeller: false,
    );
    await _db.collection('users').doc(user.uid).set(userModel.toMap());
    notifyListeners();
  }

  Future<User?> signUp({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String city,
  }) async {
    final UserCredential result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final User? user = result.user;
    if (user == null) {
      return null;
    }
    await user.updateDisplayName(name);
    await _saveNewUser(user: user, name: name, phone: phone, city: city);
    // No verification link, no Verification page.
    // The new account goes straight to Home.
    return user;
  }

  Future<User?> signIn({
    required String email,
    required String password,
  }) async {
    final UserCredential result = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    notifyListeners();
    // Background check: load the Firestore user doc for this
    // account. No screen, no waiting, no error shown if it
    // fails - Firebase Auth already accepted the credentials.
    verifyCredentialsInBackground();
    return result.user;
  }

  /// Login with ONE field: email or phone number, plus password.
  /// Phone numbers are looked up in Firestore users by phone,
  /// then login uses that user's email + the same password.
  Future<User?> signInWithEmailOrPhone({
    required String input,
    required String password,
  }) async {
    final String value = input.trim();
    if (isEmailInput(value)) {
      return signIn(email: value, password: password);
    }
    final String digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    // Try every form of the same number: typed, digits only,
    // +92 form, and local 03 form. The user may have signed
    // up with 0300... and now logs in with +92..., or reverse.
    final List<String> phoneForms = <String>[
      value,
      digits,
      normalizePhone(value),
      if (digits.startsWith('92')) '0${digits.substring(2)}',
      if (digits.startsWith('03')) digits,
    ];
    QuerySnapshot<Map<String, dynamic>>? result;
    for (final String form in phoneForms) {
      final QuerySnapshot<Map<String, dynamic>> found = await _db
          .collection('users')
          .where('phone', isEqualTo: form)
          .limit(1)
          .get();
      if (found.docs.isNotEmpty) {
        result = found;
        break;
      }
    }
    if (result == null || result.docs.isEmpty) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No account found with this phone number.',
      );
    }
    final String email =
        result.docs.first.data()['email'] as String? ?? '';
    if (email.isEmpty) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No account found with this phone number.',
      );
    }
    return signIn(email: email, password: password);
  }

  /// Email verification: free link sent by Firebase.
  Future<void> sendEmailVerification() async {
    final User? user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  /// Reload the user and return the fresh emailVerified value.
  Future<bool> refreshEmailVerified() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      return false;
    }
    await user.reload();
    final bool verified = _auth.currentUser?.emailVerified ?? false;
    if (verified) {
      await _db.collection('users').doc(user.uid).update(
        <String, dynamic>{'emailVerified': true},
      );
    }
    notifyListeners();
    return verified;
  }

  /// Phone verification: free SMS code from Firebase Phone Auth.
  /// Enable Phone in Firebase Auth > Sign-in method first.
  Future<void> sendPhoneCode({
    required String phone,
    required void Function(String verificationId) onCodeSent,
    required void Function(String message) onFailed,
  }) async {
    lastVerificationId = null;
    await _auth.verifyPhoneNumber(
      phoneNumber: normalizePhone(phone),
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Auto-verified on some phones, link it if logged in.
        final User? user = _auth.currentUser;
        if (user != null) {
          try {
            await user.linkWithCredential(credential);
            await _db.collection('users').doc(user.uid).update(
              <String, dynamic>{'phoneVerified': true},
            );
          } catch (_) {}
        }
      },
      verificationFailed: (FirebaseAuthException e) {
        onFailed(e.message ?? 'Phone verification failed. Try again.');
      },
      codeSent: (String verificationId, int? resendToken) {
        lastVerificationId = verificationId;
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        lastVerificationId = verificationId;
      },
    );
  }

  /// Check the 6-digit SMS code the user typed.
  Future<bool> verifyPhoneCode(String smsCode) async {
    final String? verificationId = lastVerificationId;
    if (verificationId == null || verificationId.isEmpty) {
      return false;
    }
    final PhoneAuthCredential credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode.trim(),
    );
    final User? user = _auth.currentUser;
    try {
      if (user != null) {
        await user.linkWithCredential(credential);
      } else {
        await _auth.signInWithCredential(credential);
      }
    } on FirebaseAuthException catch (e) {
      // Already linked to this account, treat as verified.
      if (e.code != 'credential-already-in-use' &&
          e.code != 'provider-already-linked') {
        rethrow;
      }
    }
    final User? current = _auth.currentUser;
    if (current != null) {
      await _db.collection('users').doc(current.uid).update(
        <String, dynamic>{'phoneVerified': true},
      );
    }
    notifyListeners();
    return true;
  }

  /// Forgot password: free reset link sent to the email.
  /// First check Firestore: if this email never signed up,
  /// do NOT send a link and show "No account found".
  /// Firebase alone will not throw for an unknown email
  /// (email enumeration protection), so this check is needed.
  Future<bool> isEmailRegistered(String email) async {
    final String clean = email.trim();
    final QuerySnapshot<Map<String, dynamic>> found = await _db
        .collection('users')
        .where('email', isEqualTo: clean)
        .limit(1)
        .get();
    return found.docs.isNotEmpty;
  }

  Future<void> resetPassword(String email) async {
    final String clean = email.trim();
    final bool registered = await isEmailRegistered(clean);
    if (!registered) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No account found with this email.',
      );
    }
    await _auth.sendPasswordResetEmail(email: clean);
  }

  /// In-app new password: the reset link Firebase sends
  /// contains a code (oobCode=... in the link). The user
  /// pastes that code here with a new password, and Firebase
  /// changes the password. After this, login with the NEW password.
  Future<String> verifyResetCode(String code) async {
    return _auth.verifyPasswordResetCode(code.trim());
  }

  Future<void> confirmResetPassword({
    required String code,
    required String newPassword,
  }) async {
    await _auth.confirmPasswordReset(
      code: code.trim(),
      newPassword: newPassword,
    );
  }

  /// Change password while logged in: needs the old password.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final User? user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Please login again first.',
      );
    }
    final AuthCredential credential = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
    notifyListeners();
  }

  Future<User?> signInWithGoogle() async {
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      return null;
    }
    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;
    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    final UserCredential result =
        await _auth.signInWithCredential(credential);
    final User? user = result.user;
    if (user == null) {
      return null;
    }
    notifyListeners();
    return user;
  }

  Future<void> completeGoogleProfile({required String city}) async {
    final User? user = _auth.currentUser;
    if (user == null) {
      return;
    }
    final DocumentSnapshot<Map<String, dynamic>> doc =
        await _db.collection('users').doc(user.uid).get();
    if (!doc.exists) {
      await _saveNewUser(
        user: user,
        name: user.displayName ?? 'OLX Lite User',
        phone: '',
        city: city,
      );
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
    notifyListeners();
  }
}