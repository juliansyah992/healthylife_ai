import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseService {
  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }

  static Future<void> saveImageBase64(String base64Image) async {
    String? userId = getCurrentUserId();
    if (userId != null) {
      await _firestore.collection('users').doc(userId).collection('images').add({
        'image': base64Image,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  static Future<List<String>> getImagesBase64() async {
    String? userId = getCurrentUserId();
    if (userId == null) return [];
    
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('images')
        .orderBy('timestamp', descending: true)
        .get();
    
    return snapshot.docs.map((doc) => doc['image'] as String).toList();
  }

  static Future<void> deleteImage(String docId) async {
    String? userId = getCurrentUserId();
    if (userId != null) {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('images')
          .doc(docId)
          .delete();
    }
  }

  static Stream<List<String>> streamImages() {
    String? userId = getCurrentUserId();
    if (userId == null) return Stream.value([]);
    
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('images')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc['image'] as String).toList());
  }
}
