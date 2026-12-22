import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'notification_service.dart';

class AuthService {
  static final _auth = FirebaseAuth.instance;
  static final _firestore = FirebaseFirestore.instance;

  static Future<({bool success, String message})> registerUser(String email, String password, String name) async {
    try {
      final cleanEmail = email.trim();
      final cleanName = name.trim();
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      await userCredential.user?.updateDisplayName(cleanName);
      
      // Simpan data user ke Firestore
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'email': cleanEmail,
        'name': cleanName,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint(
        '[Auth] Register berhasil: uid=${userCredential.user!.uid}, email="$cleanEmail", name="$cleanName"',
      );
      return (success: true, message: 'Registrasi berhasil!');
    } on FirebaseAuthException catch (e) {
      String message = 'Registrasi gagal.';
      if (e.code == 'weak-password') {
        message = 'Password terlalu lemah. Gunakan minimal 6 karakter dengan huruf besar, kecil, dan angka.';
      } else if (e.code == 'email-already-in-use') {
        message = 'Email sudah terdaftar.';
      } else if (e.code == 'invalid-email') {
        message = 'Format email tidak valid.';
      }
      return (success: false, message: message);
    } catch (e) {
      return (success: false, message: 'Error: ${e.toString()}');
    }
  }
  
  static Future<({bool success, String message})> loginUser(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      debugPrint(
        '[Auth] Login berhasil: uid=${cred.user?.uid}, email="$email"',
      );
      return (success: true, message: 'Login berhasil!');
    } on FirebaseAuthException catch (e) {
      debugPrint('[Auth] Login gagal (${e.code}): ${e.message}');
      String message = 'Login gagal.';
      if (e.code == 'user-not-found') {
        message = 'Email tidak terdaftar.';
      } else if (e.code == 'wrong-password') {
        message = 'Password salah.';
      } else if (e.code == 'user-disabled') {
        message = 'Akun ini telah dinonaktifkan.';
      } else if (e.code == 'invalid-email') {
        message = 'Format email tidak valid.';
      }
      return (success: false, message: message);
    } catch (e) {
      return (success: false, message: 'Error: ${e.toString()}');
    }
  }

  static Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        DocumentSnapshot doc = await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists) {
          return doc.data() as Map<String, dynamic>;
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static String? get currentUserEmail => _auth.currentUser?.email;
  static String? get currentUserName => _auth.currentUser?.displayName;
  static bool get isCurrentUserEmailVerified =>
      _auth.currentUser?.emailVerified ?? false;

  static Future<bool> reloadAndCheckEmailVerified() async {
    try {
      await _auth.currentUser?.reload();
      final verified = _auth.currentUser?.emailVerified ?? false;
      final uid = _auth.currentUser?.uid;
      if (verified && uid != null) {
        await _firestore.collection('users').doc(uid).set({
          'emailVerified': true,
        }, SetOptions(merge: true));
      }
      return verified;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> resendEmailVerification() async {
    try {
      final user = _auth.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<({
    bool success,
    String message,
    String? email,
    String? name,
    bool emailVerified,
    bool isNewUser,
  })> signInWithGoogle() async {
    try {
      UserCredential userCredential;

      if (kIsWeb) {
        final googleProvider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile')
          ..setCustomParameters({'prompt': 'select_account'});
        userCredential = await _auth.signInWithPopup(googleProvider);
      } else {
        final GoogleSignIn googleSignIn = GoogleSignIn(
          scopes: ['email', 'profile'],
        );
        final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
        if (googleUser == null) {
          return (
            success: false,
            message: 'Login Google dibatalkan.',
            email: null,
            name: null,
            emailVerified: false,
            isNewUser: false,
          );
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;
        if (googleAuth.idToken == null && googleAuth.accessToken == null) {
          return (
            success: false,
            message: 'Token verifikasi Google tidak diterima.',
            email: null,
            name: null,
            emailVerified: false,
            isNewUser: false,
          );
        }

        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        userCredential = await _auth.signInWithCredential(credential);
      }

      final User? user = userCredential.user;
      final isNewUser = userCredential.additionalUserInfo?.isNewUser ?? false;

      if (user != null) {
        if (!user.emailVerified) {
          try {
            await user.sendEmailVerification();
          } catch (_) {}
        }

        await _firestore.collection('users').doc(user.uid).set({
          'email': user.email,
          'name': user.displayName ?? 'User',
          'emailVerified': user.emailVerified,
          'authProvider': 'google',
          'lastLoginAt': FieldValue.serverTimestamp(),
          if (isNewUser) 'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        // Kirim notifikasi verifikasi masuk ketika login dengan akun Google
        await NotificationService.showNotification(
          id: 9001,
          title: user.emailVerified
              ? 'Akun Google Terverifikasi'
              : 'Verifikasi Akun Google Dikirim',
          body: user.emailVerified
              ? 'Login berhasil & terverifikasi sebagai ${user.email ?? user.displayName ?? 'Pengguna Google'}.'
              : 'Link verifikasi telah dikirim ke ${user.email ?? 'email Google Anda'}.',
        );
      }

      return (
        success: true,
        message: (user?.emailVerified ?? false)
            ? 'Login & verifikasi Google berhasil!'
            : 'Email verifikasi telah dikirim ke ${user?.email ?? 'akun Google Anda'}.',
        email: user?.email,
        name: user?.displayName,
        emailVerified: user?.emailVerified ?? false,
        isNewUser: isNewUser,
      );
    } on FirebaseAuthException catch (e) {
      return (
        success: false,
        message: 'Error auth Google: ${e.message ?? e.code}',
        email: null,
        name: null,
        emailVerified: false,
        isNewUser: false,
      );
    } on PlatformException catch (e) {
      final raw = '${e.code} ${e.message ?? ''}';
      final isConfigError = raw.contains('10') || raw.contains('sign_in_failed');
      return (
        success: false,
        message: isConfigError
            ? 'Konfigurasi Google Sign-In Android belum lengkap (SHA-1 di Firebase Console / google-services.json).'
            : 'Gagal login Google: ${e.message ?? e.code}',
        email: null,
        name: null,
        emailVerified: false,
        isNewUser: false,
      );
    } catch (e) {
      return (
        success: false,
        message: 'Error: ${e.toString()}',
        email: null,
        name: null,
        emailVerified: false,
        isNewUser: false,
      );
    }
  }

  static Future<({bool success, String message})> signInWithFacebook() async {
    try {
      final result = await FacebookAuth.instance.login(
        permissions: ['email', 'public_profile'],
      );

      if (result.status == LoginStatus.success) {
        final accessToken = result.accessToken;
        if (accessToken != null) {
          final credential = FacebookAuthProvider.credential(accessToken.token);
          final UserCredential userCredential = await _auth.signInWithCredential(credential);
          final User? user = userCredential.user;

          if (user != null) {
            await _firestore.collection('users').doc(user.uid).set({
              'email': user.email,
              'name': user.displayName ?? 'User',
              'createdAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
          return (success: true, message: 'Login Facebook berhasil!');
        }
      }
      return (success: false, message: 'Facebook sign-in gagal.');
    } on FirebaseAuthException catch (e) {
      return (success: false, message: 'Error auth Facebook: ${e.message}');
    } catch (e) {
      return (success: false, message: 'Error: ${e.toString()}');
    }
  }

  static Future<({bool success, String message})> signInWithApple() async {
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final oauthCredential = OAuthProvider("apple.com").credential(
        idToken: credential.identityToken,
        accessToken: credential.authorizationCode,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(oauthCredential);
      final User? user = userCredential.user;

      if (user != null) {
        final fullName = credential.givenName != null && credential.familyName != null
            ? '${credential.givenName} ${credential.familyName}'
            : user.displayName ?? 'User';

        await _firestore.collection('users').doc(user.uid).set({
          'email': user.email,
          'name': fullName,
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      return (success: true, message: 'Login Apple berhasil!');
    } on FirebaseAuthException catch (e) {
      return (success: false, message: 'Error auth Apple: ${e.message}');
    } catch (e) {
      return (success: false, message: 'Error: ${e.toString()}');
    }
  }

  static Future<bool> resetPassword(String email, String newPassword) async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        await user.updatePassword(newPassword);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> checkLoginStatus() async {
    return _auth.currentUser != null;
  }

  static Future<void> logout() async {
    debugPrint('[Auth] Logout: uid=${_auth.currentUser?.uid}');
    await _auth.signOut();
  }

  static String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }
}
