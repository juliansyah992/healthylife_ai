import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/health_models.dart';

class FirestoreHealthService {
  static bool get _isFirebaseReady => Firebase.apps.isNotEmpty;
  static FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static String? get _userId =>
      _isFirebaseReady ? _auth.currentUser?.uid : null;

  static Future<void> syncHealthProfile({
    required String name,
    required String email,
    String avatarPreset = 'initials',
    String avatarData = '',
    required int age,
    required String gender,
    required double height,
    required double weight,
    required double targetWeight,
    required String activityLevel,
    required List<HealthGoal> healthGoals,
    required String goalDuration,
  }) async {
    try {
      final userId = _userId;
      if (userId == null) {
        debugPrint('[Firestore] Skip syncHealthProfile: belum login Firebase');
        return;
      }

      await _firestore.collection('users').doc(userId).set({
        'name': name,
        'email': email,
        'avatarPreset': avatarPreset,
        'photoBase64': avatarData,
        'age': age,
        'gender': gender,
        'height': height,
        'weight': weight,
        'targetWeight': targetWeight,
        'activityLevel': activityLevel,
        'healthGoals': healthGoals.map((g) => g.label).toList(),
        'goalDuration': goalDuration,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint(
        '[Firestore] Profil tersimpan ($userId): name="$name", email="$email", photoBase64=${avatarData.length} chars',
      );
    } on FirebaseException catch (e) {
      debugPrint(
        '[Firestore] Gagal syncHealthProfile (${e.code}): ${e.message}',
      );
      if (e.code == 'unavailable') {
        final savedViaRest = await _syncProfileViaRest(
          userId: _userId ?? '',
          name: name,
          email: email,
          avatarPreset: avatarPreset,
          avatarData: avatarData,
          age: age,
          gender: gender,
          height: height,
          weight: weight,
          targetWeight: targetWeight,
          activityLevel: activityLevel,
          healthGoals: healthGoals,
          goalDuration: goalDuration,
        );
        if (savedViaRest) return;
      }
      rethrow;
    } catch (e) {
      debugPrint('Error syncing health profile: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>?> getHealthProfile([String? uid]) async {
    final userId = uid ?? _userId;
    if (userId == null || userId.isEmpty) {
      debugPrint('[Firestore] Skip getHealthProfile: User ID null');
      return null;
    }
    if (!_isFirebaseReady) return null;

    final docRef = _firestore.collection('users').doc(userId);
    const retryDelays = [
      Duration(milliseconds: 500),
      Duration(milliseconds: 1200),
    ];

    for (var attempt = 0; attempt <= retryDelays.length; attempt++) {
      try {
        final doc = await docRef.get();
        if (!doc.exists) {
          debugPrint('[Firestore] Profil users/$userId belum ada di server.');
          return null;
        }
        final data = doc.data();
        if (attempt > 0) {
          debugPrint(
            '[Firestore] Retry ke-$attempt berhasil memuat profil users/$userId',
          );
        } else {
          debugPrint(
            '[Firestore] Profil dimuat ($userId): name="${data?['name']}", photoBase64=${(data?['photoBase64'] as String?)?.length ?? 0} chars',
          );
        }
        return data;
      } on FirebaseException catch (e) {
        final isTransient = e.code == 'unavailable' ||
            e.code == 'deadline-exceeded' ||
            e.code == 'aborted';
        if (isTransient && attempt < retryDelays.length) {
          final delay = retryDelays[attempt];
          debugPrint(
            '[Firestore] Gagal ambil data (${e.code}), retry ke-${attempt + 1} dalam ${delay.inMilliseconds}ms...',
          );
          await Future<void>.delayed(delay);
          continue;
        }

        if (isTransient) {
          // Coba REST API fallback agar terhindar dari masalah WebChannel di Chrome
          final restResult = await _getProfileViaRest(userId);
          if (restResult.reachedServer) {
            return restResult.data;
          }

          try {
            final cached =
                await docRef.get(const GetOptions(source: Source.cache));
            if (cached.exists && cached.data() != null) {
              debugPrint(
                '[Firestore] Menggunakan data cache lokal untuk users/$userId',
              );
              return cached.data();
            }
          } catch (_) {}

          // Jangan return null yang bisa dianggap "dokumen kosong" — lempar error
          // agar caller mempertahankan state lokal yang sudah dimuat.
          rethrow;
        }

        debugPrint(
          '[Firestore] Gagal getHealthProfile (${e.code}): ${e.message}',
        );
        return null;
      } catch (e) {
        debugPrint('[Firestore] Gagal ambil data: $e');
        return null;
      }
    }
    return null;
  }

  static Future<void> saveFullDailyLog(DailyHealthLog log) async {
    final userId = _userId;
    if (userId == null) throw Exception('User not authenticated');
    final data = <String, dynamic>{
      ...log.toJson(),
      'calories': log.consumedCalories,
      'updatedAtIso': DateTime.now().toIso8601String(),
    };
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('dailyLogs')
          .doc(log.dateKey)
          .set({
        ...data,
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint(
        '[Firestore] DailyLog tersimpan (${log.dateKey}): kal=${log.consumedCalories}, steps=${log.steps}, air=${log.waterGlasses}, meals=${log.meals.length}',
      );
    } on FirebaseException catch (e) {
      debugPrint(
        '[Firestore] Gagal saveFullDailyLog (${e.code}): ${e.message}',
      );
      if (e.code == 'unavailable') {
        final ok = await _patchDocumentViaRest(
          documentPath: 'users/$userId/dailyLogs/${log.dateKey}',
          data: data,
        );
        if (ok) return;
      }
      rethrow;
    } catch (e) {
      debugPrint('Error saving daily log: $e');
      rethrow;
    }
  }

  static Future<Map<String, DailyHealthLog>> getAllDailyLogs([
    String? uid,
  ]) async {
    final userId = uid ?? _userId;
    if (userId == null || userId.isEmpty || !_isFirebaseReady) return {};

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('dailyLogs')
          .get();
      final result = <String, DailyHealthLog>{};
      for (final doc in snapshot.docs) {
        final raw = doc.data();
        if (raw['meals'] is List || raw['schedules'] is List) {
          final log = DailyHealthLog.fromJson({
            ...raw,
            'dateKey': raw['dateKey'] as String? ?? doc.id,
          });
          result[log.dateKey] = log;
        }
      }
      debugPrint(
        '[Firestore] DailyLogs dimuat ($userId): ${result.length} hari',
      );
      return result;
    } on FirebaseException catch (e) {
      debugPrint(
        '[Firestore] Gagal getAllDailyLogs (${e.code}): ${e.message}',
      );
      if (e.code == 'unavailable') {
        return _getCollectionViaRest(
          collectionPath: 'users/$userId/dailyLogs',
        );
      }
      return {};
    } catch (e) {
      debugPrint('Error getting all daily logs: $e');
      return {};
    }
  }

  static Future<void> syncUserMeta({
    List<MealItem>? favoriteCatalog,
    Map<String, dynamic>? preferences,
    Map<String, dynamic>? sleepSchedule,
  }) async {
    final userId = _userId;
    if (userId == null) return;
    final data = <String, dynamic>{};
    if (favoriteCatalog != null) {
      data['favoriteCatalog'] = favoriteCatalog.map((m) => m.toJson()).toList();
    }
    if (preferences != null) {
      data['preferences'] = preferences;
    }
    if (sleepSchedule != null) {
      data['sleepSchedule'] = sleepSchedule;
    }
    if (data.isEmpty) return;

    try {
      await _firestore.collection('users').doc(userId).set({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('[Firestore] UserMeta tersimpan ($userId): ${data.keys.join(', ')}');
    } on FirebaseException catch (e) {
      debugPrint('[Firestore] Gagal syncUserMeta (${e.code}): ${e.message}');
      if (e.code == 'unavailable') {
        await _patchDocumentViaRest(documentPath: 'users/$userId', data: data);
      }
    } catch (e) {
      debugPrint('Error syncUserMeta: $e');
    }
  }

  static Future<void> saveDailyLog({
    required String dateKey,
    required int calories,
    required int waterGlasses,
    required int steps,
    required int exerciseMinutes,
    required double sleepHours,
  }) async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('dailyLogs')
          .doc(dateKey)
          .set({
        'dateKey': dateKey,
        'calories': calories,
        'waterGlasses': waterGlasses,
        'steps': steps,
        'exerciseMinutes': exerciseMinutes,
        'sleepHours': sleepHours,
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving daily log: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>?> getDailyLog(String dateKey) async {
    try {
      final userId = _userId;
      if (userId == null) return null;

      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('dailyLogs')
          .doc(dateKey)
          .get();

      return doc.data();
    } catch (e) {
      debugPrint('Error getting daily log: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> getDailyLogsRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final userId = _userId;
      if (userId == null) return [];

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('dailyLogs')
          .where('timestamp', isGreaterThanOrEqualTo: startDate)
          .where('timestamp', isLessThanOrEqualTo: endDate)
          .orderBy('timestamp', descending: true)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      debugPrint('Error getting daily logs range: $e');
      return [];
    }
  }

  static Future<void> saveChatMessage({
    required String role,
    required String message,
  }) async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('chatHistory')
          .add({
        'role': role,
        'message': message,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error saving chat message: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getChatHistory({
    int limit = 50,
  }) async {
    try {
      final userId = _userId;
      if (userId == null) return [];

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('chatHistory')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      debugPrint('Error getting chat history: $e');
      return [];
    }
  }

  static Future<void> saveFavoriteMeal({
    required String mealName,
    required int calories,
    required int protein,
    required int carbs,
    required int fat,
  }) async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favoriteMeals')
          .doc(mealName)
          .set({
        'name': mealName,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'savedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving favorite meal: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getFavoriteMeals() async {
    try {
      final userId = _userId;
      if (userId == null) return [];

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('favoriteMeals')
          .orderBy('savedAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      debugPrint('Error getting favorite meals: $e');
      return [];
    }
  }

  static Future<void> deleteHealthData() async {
    try {
      final userId = _userId;
      if (userId == null) throw Exception('User not authenticated');

      final batch = _firestore.batch();
      
      final dailyLogs = await _firestore
          .collection('users')
          .doc(userId)
          .collection('dailyLogs')
          .get();
      for (final doc in dailyLogs.docs) {
        batch.delete(doc.reference);
      }

      final chats = await _firestore
          .collection('users')
          .doc(userId)
          .collection('chatHistory')
          .get();
      for (final doc in chats.docs) {
        batch.delete(doc.reference);
      }

      final meals = await _firestore
          .collection('users')
          .doc(userId)
          .collection('favoriteMeals')
          .get();
      for (final doc in meals.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      debugPrint('Error deleting health data: $e');
      rethrow;
    }
  }

  static Future<String?> _getFreshIdToken({bool forceRefresh = false}) async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      return await user.getIdToken(forceRefresh);
    } catch (e) {
      debugPrint('[Firestore REST] Gagal mengambil idToken: $e');
      return null;
    }
  }

  static void _logRest403(String operation, String body) {
    debugPrint(
      '[Firestore REST] 403 PERMISSION_DENIED saat $operation. '
      'Ini bukan masalah koneksi offline — periksa Firebase Auth idToken, '
      'Firestore Rules (users/{uid}), pembatasan API Key Web, dan status layanan firestore.googleapis.com di Google Cloud Console.\n'
      'Detail: $body',
    );
  }

  static Future<({bool reachedServer, Map<String, dynamic>? data})>
      _getProfileViaRest(String userId) async {
    try {
      var token = await _getFreshIdToken();
      if (token == null || token.isEmpty) {
        return (reachedServer: false, data: null);
      }
      final projectId = Firebase.app().options.projectId;
      final url = Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/users/$userId',
      );
      var resp = await http
          .get(url, headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 6));

      if (resp.statusCode == 401 || resp.statusCode == 403) {
        final refreshed = await _getFreshIdToken(forceRefresh: true);
        if (refreshed != null && refreshed.isNotEmpty) {
          token = refreshed;
          resp = await http
              .get(url, headers: {'Authorization': 'Bearer $token'})
              .timeout(const Duration(seconds: 6));
        }
      }

      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
        final fields =
            decoded['fields'] as Map<String, dynamic>? ?? <String, dynamic>{};
        final parsed = _decodeFirestoreFields(fields);
        debugPrint(
          '[Firestore REST] Profil dimuat ($userId): name="${parsed['name']}", photoBase64=${(parsed['photoBase64'] as String?)?.length ?? 0} chars',
        );
        return (reachedServer: true, data: parsed);
      }

      if (resp.statusCode == 404) {
        debugPrint(
          '[Firestore REST] 404 untuk users/$userId: ${resp.body}',
        );
        return (reachedServer: true, data: null);
      }

      if (resp.statusCode == 403) {
        _logRest403('GET users/$userId', resp.body);
        return (reachedServer: false, data: null);
      }

      debugPrint(
        '[Firestore REST] Gagal GET (${resp.statusCode}): ${resp.body}',
      );
      return (reachedServer: false, data: null);
    } catch (e) {
      debugPrint('[Firestore REST] Error GET: $e');
      return (reachedServer: false, data: null);
    }
  }

  static Future<bool> _syncProfileViaRest({
    required String userId,
    required String name,
    required String email,
    required String avatarPreset,
    required String avatarData,
    required int age,
    required String gender,
    required double height,
    required double weight,
    required double targetWeight,
    required String activityLevel,
    required List<HealthGoal> healthGoals,
    required String goalDuration,
  }) async {
    if (userId.isEmpty) return false;
    try {
      var token = await _getFreshIdToken();
      if (token == null || token.isEmpty) return false;
      final projectId = Firebase.app().options.projectId;
      final maskParams = [
        'name',
        'email',
        'avatarPreset',
        'photoBase64',
        'age',
        'gender',
        'height',
        'weight',
        'targetWeight',
        'activityLevel',
        'healthGoals',
        'goalDuration',
      ].map((f) => 'updateMask.fieldPaths=$f').join('&');

      final url = Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/users/$userId?$maskParams',
      );
      final body = jsonEncode({
        'fields': {
          'name': {'stringValue': name},
          'email': {'stringValue': email},
          'avatarPreset': {'stringValue': avatarPreset},
          'photoBase64': {'stringValue': avatarData},
          'age': {'integerValue': age.toString()},
          'gender': {'stringValue': gender},
          'height': {'doubleValue': height},
          'weight': {'doubleValue': weight},
          'targetWeight': {'doubleValue': targetWeight},
          'activityLevel': {'stringValue': activityLevel},
          'healthGoals': {
            'arrayValue': {
              'values': healthGoals
                  .map((g) => {'stringValue': g.label})
                  .toList(),
            },
          },
          'goalDuration': {'stringValue': goalDuration},
        },
      });
      var resp = await http
          .patch(
            url,
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 8));

      if (resp.statusCode == 401 || resp.statusCode == 403) {
        final refreshed = await _getFreshIdToken(forceRefresh: true);
        if (refreshed != null && refreshed.isNotEmpty) {
          token = refreshed;
          resp = await http
              .patch(
                url,
                headers: {
                  'Authorization': 'Bearer $token',
                  'Content-Type': 'application/json',
                },
                body: body,
              )
              .timeout(const Duration(seconds: 8));
        }
      }

      if (resp.statusCode == 200) {
        debugPrint(
          '[Firestore REST] Profil tersimpan ($userId): name="$name", photoBase64=${avatarData.length} chars',
        );
        return true;
      }
      if (resp.statusCode == 403) {
        _logRest403('PATCH users/$userId', resp.body);
        return false;
      }
      debugPrint(
        '[Firestore REST] Gagal PATCH (${resp.statusCode}): ${resp.body}',
      );
      return false;
    } catch (e) {
      debugPrint('[Firestore REST] Error PATCH: $e');
      return false;
    }
  }

  static Future<bool> _patchDocumentViaRest({
    required String documentPath,
    required Map<String, dynamic> data,
  }) async {
    try {
      var token = await _getFreshIdToken();
      if (token == null || token.isEmpty) return false;
      final projectId = Firebase.app().options.projectId;
      final maskParams =
          data.keys.map((k) => 'updateMask.fieldPaths=$k').join('&');
      final url = Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/$documentPath?$maskParams',
      );
      final encodedFields = <String, dynamic>{};
      for (final entry in data.entries) {
        encodedFields[entry.key] = _encodeFirestoreValue(entry.value);
      }
      final body = jsonEncode({'fields': encodedFields});
      var resp = await http
          .patch(
            url,
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 8));

      if (resp.statusCode == 401 || resp.statusCode == 403) {
        final refreshed = await _getFreshIdToken(forceRefresh: true);
        if (refreshed != null && refreshed.isNotEmpty) {
          token = refreshed;
          resp = await http
              .patch(
                url,
                headers: {
                  'Authorization': 'Bearer $token',
                  'Content-Type': 'application/json',
                },
                body: body,
              )
              .timeout(const Duration(seconds: 8));
        }
      }

      if (resp.statusCode == 200) {
        debugPrint('[Firestore REST] Tersimpan: $documentPath');
        return true;
      }
      if (resp.statusCode == 403) {
        _logRest403('PATCH $documentPath', resp.body);
      } else {
        debugPrint(
          '[Firestore REST] Gagal PATCH $documentPath (${resp.statusCode}): ${resp.body}',
        );
      }
      return false;
    } catch (e) {
      debugPrint('[Firestore REST] Error PATCH $documentPath: $e');
      return false;
    }
  }

  static Future<Map<String, DailyHealthLog>> _getCollectionViaRest({
    required String collectionPath,
  }) async {
    try {
      var token = await _getFreshIdToken();
      if (token == null || token.isEmpty) return {};
      final projectId = Firebase.app().options.projectId;
      final url = Uri.parse(
        'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/$collectionPath?pageSize=60',
      );
      var resp = await http
          .get(url, headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 401 || resp.statusCode == 403) {
        final refreshed = await _getFreshIdToken(forceRefresh: true);
        if (refreshed != null && refreshed.isNotEmpty) {
          token = refreshed;
          resp = await http
              .get(url, headers: {'Authorization': 'Bearer $token'})
              .timeout(const Duration(seconds: 8));
        }
      }
      if (resp.statusCode != 200) return {};
      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      final docs = decoded['documents'] as List<dynamic>? ?? const [];
      final result = <String, DailyHealthLog>{};
      for (final item in docs) {
        if (item is! Map<String, dynamic>) continue;
        final fields = item['fields'] as Map<String, dynamic>? ?? {};
        final parsed = _decodeFirestoreFields(fields);
        final docName = (item['name'] as String?)?.split('/').last ?? '';
        if (parsed['meals'] is List || parsed['schedules'] is List) {
          final log = DailyHealthLog.fromJson({
            ...parsed,
            'dateKey': parsed['dateKey'] as String? ?? docName,
          });
          result[log.dateKey] = log;
        }
      }
      debugPrint(
        '[Firestore REST] DailyLogs dimuat ($collectionPath): ${result.length} hari',
      );
      return result;
    } catch (e) {
      debugPrint('[Firestore REST] Error GET $collectionPath: $e');
      return {};
    }
  }

  static Map<String, dynamic> _encodeFirestoreValue(dynamic value) {
    if (value == null) return {'nullValue': null};
    if (value is bool) return {'booleanValue': value};
    if (value is int) return {'integerValue': value.toString()};
    if (value is double) return {'doubleValue': value};
    if (value is String) return {'stringValue': value};
    if (value is List) {
      return {
        'arrayValue': {
          'values': value.map(_encodeFirestoreValue).toList(),
        },
      };
    }
    if (value is Map) {
      final fields = <String, dynamic>{};
      value.forEach((k, v) {
        fields[k.toString()] = _encodeFirestoreValue(v);
      });
      return {
        'mapValue': {'fields': fields},
      };
    }
    return {'stringValue': value.toString()};
  }

  static dynamic _decodeFirestoreValue(Map<String, dynamic> v) {
    if (v.containsKey('stringValue')) return v['stringValue'] as String;
    if (v.containsKey('integerValue')) {
      return int.tryParse(v['integerValue'].toString()) ?? 0;
    }
    if (v.containsKey('doubleValue')) {
      return (v['doubleValue'] as num).toDouble();
    }
    if (v.containsKey('booleanValue')) return v['booleanValue'] as bool;
    if (v.containsKey('nullValue')) return null;
    if (v.containsKey('arrayValue')) {
      final arr = v['arrayValue'] as Map<String, dynamic>?;
      final values = arr?['values'] as List<dynamic>? ?? const [];
      return values
          .whereType<Map<String, dynamic>>()
          .map(_decodeFirestoreValue)
          .toList();
    }
    if (v.containsKey('mapValue')) {
      final map = v['mapValue'] as Map<String, dynamic>?;
      final fields = map?['fields'] as Map<String, dynamic>? ?? const {};
      return _decodeFirestoreFields(fields);
    }
    return null;
  }

  static Map<String, dynamic> _decodeFirestoreFields(
    Map<String, dynamic> fields,
  ) {
    final result = <String, dynamic>{};
    for (final entry in fields.entries) {
      final v = entry.value;
      if (v is! Map<String, dynamic>) continue;
      result[entry.key] = _decodeFirestoreValue(v);
    }
    return result;
  }
}