import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class FirebaseAuthRepository {
  FirebaseAuthRepository._({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  static final FirebaseAuthRepository instance = FirebaseAuthRepository._();

  static final ValueNotifier<bool> registrationInProgress = ValueNotifier(
    false,
  );

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  Future<void>? _googleInitialization;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user != null) await _ensureUserDocument(user);
    return credential;
  }

  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    registrationInProgress.value = true;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw StateError('Firebase tidak mengembalikan user baru.');
      }
      await user.updateDisplayName(name.trim());
      await _ensureUserDocument(user, name: name.trim());
      await _auth.signOut();
      return credential;
    } catch (_) {
      if (_auth.currentUser != null) await _auth.signOut();
      rethrow;
    } finally {
      registrationInProgress.value = false;
    }
  }

  Future<void> updateProfile({
    required String name,
    required String email,
    required String photoUrl,
    required String address,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Silakan login kembali.');
    final cleanEmail = email.trim();
    if (cleanEmail != (user.email ?? '')) {
      await user.verifyBeforeUpdateEmail(cleanEmail);
    }
    await user.updateDisplayName(name.trim());
    await user.updatePhotoURL(photoUrl.isEmpty ? null : photoUrl);
    await _firestore.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': name.trim(),
      'email': cleanEmail,
      'photoUrl': photoUrl,
      'address': address.trim(),
    }, SetOptions(merge: true));
  }

  Future<UserCredential> signInWithGoogle() async {
    if (kIsWeb) {
      final credential = await _auth.signInWithPopup(GoogleAuthProvider());
      final user = credential.user;
      if (user != null) {
        await _ensureUserDocument(
          user,
          name: user.displayName,
          photoUrl: user.photoURL,
        );
      }
      return credential;
    }

    await (_googleInitialization ??= GoogleSignIn.instance.initialize());
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'google-id-token-missing',
        message: 'Google Sign-In tidak memberikan ID token.',
      );
    }
    final authCredential = GoogleAuthProvider.credential(idToken: idToken);
    final result = await _auth.signInWithCredential(authCredential);
    final user = result.user;
    if (user != null) {
      await _ensureUserDocument(
        user,
        name: account.displayName,
        photoUrl: account.photoUrl,
      );
    }
    return result;
  }

  Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() async {
    if (!kIsWeb) {
      try {
        await (_googleInitialization ??= GoogleSignIn.instance.initialize());
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Firebase sign-out still needs to complete if Google has no local session.
      }
    }
    await _auth.signOut();
  }

  Stream<Map<String, dynamic>> watchUserProfile(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((snapshot) => snapshot.data() ?? <String, dynamic>{});

  Future<Map<String, dynamic>> getUserProfile(String uid) async =>
      (await _firestore.collection('users').doc(uid).get()).data() ??
      <String, dynamic>{};

  Future<void> updateAddress(String uid, String address) => _firestore
      .collection('users')
      .doc(uid)
      .set({'address': address.trim()}, SetOptions(merge: true));

  Future<void> _ensureUserDocument(
    User user, {
    String? name,
    String? photoUrl,
  }) async {
    final ref = _firestore.collection('users').doc(user.uid);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      final existing = snapshot.data() ?? <String, dynamic>{};
      final resolvedName = (name?.trim().isNotEmpty ?? false)
          ? name!.trim()
          : (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : (existing['name'] as String? ?? 'Prelovers');
      if (!snapshot.exists) {
        transaction.set(ref, {
          'uid': user.uid,
          'name': resolvedName,
          'email': user.email ?? '',
          'photoUrl': photoUrl ?? user.photoURL ?? '',
          'address': '',
          'sellerBalance': 0,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return;
      }
      transaction.set(ref, {
        'uid': user.uid,
        'name': resolvedName,
        'email': user.email ?? '',
        if (photoUrl != null || user.photoURL != null)
          'photoUrl': photoUrl ?? user.photoURL,
      }, SetOptions(merge: true));
    });
  }
}

String firebaseAuthErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    return switch (error.code) {
      'email-already-in-use' => 'Email ini sudah terdaftar.',
      'invalid-email' => 'Format email tidak valid.',
      'weak-password' => 'Password terlalu lemah. Gunakan minimal 6 karakter.',
      'user-disabled' => 'Akun ini dinonaktifkan.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'Email atau password tidak cocok.',
      'too-many-requests' =>
        'Terlalu banyak percobaan. Coba lagi beberapa saat.',
      'network-request-failed' =>
        'Tidak dapat terhubung. Periksa koneksi internet.',
      'google-id-token-missing' => 'Google Sign-In gagal mengambil token akun.',
      _ => error.message ?? 'Autentikasi gagal. Silakan coba lagi.',
    };
  }
  if (error is GoogleSignInException &&
      error.code == GoogleSignInExceptionCode.canceled) {
    return 'Proses masuk dengan Google dibatalkan.';
  }
  return 'Terjadi kesalahan. Silakan coba lagi.';
}
