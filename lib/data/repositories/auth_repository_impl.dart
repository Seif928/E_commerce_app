import 'package:e_commerce_app/data/datasources/api_paths.dart';
import 'package:e_commerce_app/data/datasources/firestore_services.dart';
import 'package:e_commerce_app/data/models/user_data.dart';
import 'package:e_commerce_app/domain/entities/app_user.dart';
import 'package:e_commerce_app/domain/repositories/auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthRepositoryImpl implements AuthRepository {
  final _firebaseAuth = FirebaseAuth.instance;
  final _googleSignIn = GoogleSignIn.instance;
  bool _googleInitialized = false;

  Future<void> _initGoogleSignIn() async {
    if (_googleInitialized) return;
    await _googleSignIn.initialize();
    _googleInitialized = true;
  }

  @override
  Future<bool> loginWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return userCredential.user != null;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? 'Login failed (${e.code})');
    }
  }

  @override
  Future<bool> registerWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return userCredential.user != null;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? 'Registration failed (${e.code})');
    }
  }

  Future<void> _ensureSocialUserDocument(User? user) async {
    if (user == null) return;
    final doc =
        await FirestoreServices.instance.firestore
            .doc(ApiPaths.user(user.uid))
            .get();
    if (!doc.exists || doc.data() == null) {
      await saveUserData(
        AppUser(
          id: user.uid,
          password: '',
          username: user.displayName ?? user.email?.split('@').first ?? 'User',
          email: user.email ?? '',
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
    }
  }

  @override
  Future<bool> authenticateWithGoogle() async {
    try {
      if (kIsWeb) {
        final googleProvider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile');
        final userCredential = await _firebaseAuth.signInWithPopup(
          googleProvider,
        );
        await _ensureSocialUserDocument(userCredential.user);
        return userCredential.user != null;
      }

      await _initGoogleSignIn();

      final GoogleSignInAccount gUser = await _googleSignIn.authenticate();

      final idToken = gUser.authentication.idToken;

      final authorization = await gUser.authorizationClient.authorizeScopes([
        'email',
        'profile',
      ]);

      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: authorization.accessToken,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );
      await _ensureSocialUserDocument(userCredential.user);
      return userCredential.user != null;
    } on GoogleSignInException catch (e) {
      throw Exception(e.description ?? 'Google sign-in cancelled or failed');
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? 'Google authentication failed (${e.code})');
    }
  }

  @override
  Future<bool> authenticateWithFacebook() async {
    try {
      final loginResult = await FacebookAuth.instance.login();
      if (loginResult.status != LoginStatus.success) {
        throw Exception(
          loginResult.message ?? 'Facebook authentication cancelled or failed',
        );
      }

      final accessToken = loginResult.accessToken;
      if (accessToken == null) {
        throw Exception('Facebook access token is missing');
      }

      final credential = FacebookAuthProvider.credential(
        accessToken.tokenString,
      );
      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );
      await _ensureSocialUserDocument(userCredential.user);
      return userCredential.user != null;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? 'Facebook authentication failed (${e.code})');
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? 'Failed to send reset email (${e.code})');
    }
  }

  @override
  Future<void> logout() async {
    if (!kIsWeb) {
      try {
        await _googleSignIn.signOut();
      } catch (_) {}
      try {
        await FacebookAuth.instance.logOut();
      } catch (_) {}
    }
    try {
      await _firebaseAuth.signOut();
    } catch (_) {}
  }

  @override
  String? get currentUserId => _firebaseAuth.currentUser?.uid;

  @override
  Future<void> saveUserData(AppUser user) async {
    final currentUser = _firebaseAuth.currentUser;
    final providerId =
        currentUser?.providerData.isNotEmpty == true
            ? currentUser!.providerData.first.providerId
            : 'password';
    final userData = UserData(
      id: user.id,
      username: user.username,
      password: user.password,
      email: user.email,
      createdAt: user.createdAt,
      providerId: providerId,
    );
    await FirestoreServices.instance.setData(
      path: ApiPaths.user(user.id),
      data: userData.toMap(),
    );
  }
}