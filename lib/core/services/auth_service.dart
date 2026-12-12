import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:superthai/core/enums/user_role.dart';

class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  static AuthService get instance => _instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  UserRole _userRole = UserRole.member;
  UserRole get userRole => _userRole;
  String? get role => _userRole.value;
  bool get isAdmin => _userRole.isAdmin;

  StreamSubscription? _roleSubscription;

  AuthService._internal() {
    _auth.authStateChanges().listen((user) {
      _roleSubscription?.cancel();
      if (user != null) {
        _listenToUserRole(user.uid);
      } else {
        _userRole = UserRole.member;
      }
      notifyListeners();
    });
  }

  void _listenToUserRole(String uid) {
    _roleSubscription = _db.collection('users').doc(uid).snapshots().listen((
      doc,
    ) {
      UserRole newRole = UserRole.member;
      if (doc.exists) {
        newRole = UserRole.fromString(doc.data()?['role']);

        final docName = doc.data()?['displayName'] as String?;
        if (docName != null &&
            docName.isNotEmpty &&
            (_auth.currentUser?.displayName == null ||
                _auth.currentUser!.displayName!.isEmpty)) {
          _auth.currentUser?.updateDisplayName(docName);
        }
      }

      _userRole = newRole;
      notifyListeners();
    });
  }

  Stream<User?> get userChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
    notifyListeners();
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> signup(String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    if (cred.user != null) {
      await _db.collection('users').doc(cred.user!.uid).set({
        'email': email,
        'role': UserRole.member.value,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    notifyListeners();
  }

  Future<UserCredential?> signInWithGoogle() async {
    final GoogleSignIn googleSignIn = GoogleSignIn();
    final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      return null;
    }

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;
    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final cred = await _auth.signInWithCredential(credential);
    if (cred.user != null) {
      final userDoc = await _db.collection('users').doc(cred.user!.uid).get();
      if (!userDoc.exists) {
        await _db.collection('users').doc(cred.user!.uid).set({
          'email': cred.user!.email,
          'displayName': cred.user!.displayName,
          'role': UserRole.member.value,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        final existingName = userDoc.data()?['displayName'];
        if ((existingName == null || existingName.toString().isEmpty) &&
            cred.user!.displayName != null) {
          await userDoc.reference.update({
            'displayName': cred.user!.displayName,
          });
        }
      }
    }
    notifyListeners();
    return cred;
  }

  Future<void> logout() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await _auth.signOut();
    _userRole = UserRole.member;
    notifyListeners();
  }

  Future<void> makeAdmin(String email) async {
    final query = await _db
        .collection('users')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      throw "No account found with email: $email";
    }

    final userDoc = query.docs.first;
    await userDoc.reference.update({'role': UserRole.admin.value});
    notifyListeners();
  }

  Future<void> updateProfileName(String name) async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.updateDisplayName(name);

      await _db.collection('users').doc(user.uid).set({
        'displayName': name,
        'email': user.email,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await user.reload();
      notifyListeners();
    }
  }

  Future<void> changePassword(String oldPassword, String newPassword) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) return;

    final credential = EmailAuthProvider.credential(
      email: user.email!,
      password: oldPassword,
    );

    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
    notifyListeners();
  }
}

final authService = AuthService.instance;
