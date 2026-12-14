import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class AuthService {
  static final _auth = FirebaseAuth.instance;
  static final _firestore = FirebaseFirestore.instance;

  static Future<bool> registerUser(String email, String password, String name) async {
    try {
      print('Register started: $email, $name');
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      print('User created: ${userCredential.user!.uid}');
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'email': email,
        'name': name,
        'createdAt': FieldValue.serverTimestamp(),
      });
      print('Profile saved to Firestore');
      return true;
    } catch (e) {
      print('Register error: $e');
      return false;
    }
  }

  static Future<bool> loginUser(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        DocumentSnapshot doc = await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists) {
          print('Profile loaded: ${doc.data()}');
          return doc.data() as Map<String, dynamic>;
        } else {
          print('User document tidak ada di Firestore');
        }
      } else {
        print('User tidak login');
      }
      return null;
    } catch (e) {
      print('Error getUserProfile: $e');
      return null;
    }
  }

  static Future<bool> signInWithGoogle() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return false;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      final User? user = userCredential.user;

      if (user != null) {
        await _firestore.collection('users').doc(user.uid).set({
          'email': user.email,
          'name': user.displayName ?? 'User',
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      return true;
    } catch (e) {
      print('Google Sign-In error: $e');
      return false;
    }
  }

  static Future<bool> signInWithFacebook() async {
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
          return true;
        }
      }
      return false;
    } catch (e) {
      print('Facebook Sign-In error: $e');
      return false;
    }
  }

  static Future<bool> signInWithApple() async {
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
      return true;
    } catch (e) {
      print('Apple Sign-In error: $e');
      return false;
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
    await _auth.signOut();
  }

  static String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }
}
