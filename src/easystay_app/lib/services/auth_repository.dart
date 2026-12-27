import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

class AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentFirebaseUser => _auth.currentUser;

  /// Enforces BR-08: creates `users/{uid}` with `role: 'guest'` only if absent.
  /// Never overwrites an existing host/guest role or writes a client-supplied role.
  Future<AppUser> ensureUserDocument(User user) async {
    final userRef = _firestore.collection('users').doc(user.uid);
    final snap = await userRef.get();

    if (!snap.exists) {
      await userRef.set(<String, dynamic>{
        'uid': user.uid,
        'role': RoleEnum.guest.wireValue,
        'displayName': user.displayName ?? '',
        'email': user.email ?? '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final created = await userRef.get();
      return AppUser.fromMap(created.id, created.data() ?? const <String, dynamic>{});
    }

    return AppUser.fromMap(snap.id, snap.data() ?? const <String, dynamic>{});
  }

  Stream<AppUser> watchAppUser(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map(
          (doc) => AppUser.fromMap(
            doc.id,
            doc.data() ?? const <String, dynamic>{},
          ),
        );
  }

  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Sign-in succeeded without a Firebase user.');
    }
    return ensureUserDocument(user);
  }

  Future<AppUser> registerWithEmail({
    required String email,
    required String password,
    String displayName = '',
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Registration succeeded without a Firebase user.');
    }

    final trimmed = displayName.trim();
    if (trimmed.isNotEmpty) {
      await user.updateDisplayName(trimmed);
    }

    return ensureUserDocument(user);
  }

  /// BR-08 safe profile update: explicitly omits `role` and `uid`.
  Future<void> updateDisplayName(String displayName) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in required to update profile.');
    }

    final trimmed = displayName.trim();
    await user.updateDisplayName(trimmed);
    await _firestore.collection('users').doc(user.uid).set(
      <String, dynamic>{
        'displayName': trimmed,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> signOut() => _auth.signOut();
}