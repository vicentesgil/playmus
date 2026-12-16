import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

class Session extends ChangeNotifier {
  final api = ApiClient();
  bool isLoggedIn = false;
  int? userId;
  String? email;
  String? nick;
  bool profileComplete = false;
  String? postalCode;
  String? homeLocationLabel;
  Future<void>? _googleSignInInit;

  Future<GoogleSignIn> _ensureGoogleSignInInitialized() async {
    _googleSignInInit ??= GoogleSignIn.instance.initialize();
    await _googleSignInInit;
    return GoogleSignIn.instance;
  }

  Future<void> load() async {
    final fbUser = FirebaseAuth.instance.currentUser;
    if (fbUser != null) {
      isLoggedIn = true;
      email = fbUser.email;
      await syncProfile();
      notifyListeners();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final t = prefs.getString('token');
    if (t != null) {
      api.token = t;
      isLoggedIn = true;
      await syncProfile();
      notifyListeners();
    }
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    api.token = token;
    email = FirebaseAuth.instance.currentUser?.email;
    isLoggedIn = true;
    await syncProfile();
    notifyListeners();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    api.token = null;
    try {
      await FirebaseAuth.instance.signOut();
      if (!kIsWeb && _googleSignInInit != null) {
        await _googleSignInInit;
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    isLoggedIn = false;
    nick = null;
    profileComplete = false;
    notifyListeners();
  }

  Future<String?> signInWithGoogle() async {
    try {
      late UserCredential credential;
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({'prompt': 'select_account'});
        credential = await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        final googleSignIn = await _ensureGoogleSignInInitialized();
        GoogleSignInAccount googleUser;
        try {
          googleUser = await googleSignIn.authenticate(
            scopeHint: const <String>['email'],
          );
        } on GoogleSignInException catch (e) {
          switch (e.code) {
            case GoogleSignInExceptionCode.canceled:
            case GoogleSignInExceptionCode.interrupted:
            case GoogleSignInExceptionCode.uiUnavailable:
              return 'cancelled';
            default:
              return e.code.name;
          }
        }
        final googleAuth = googleUser.authentication;
        final idToken = googleAuth.idToken;
        if (idToken == null || idToken.isEmpty) {
          return 'token-missing';
        }
        final oauthCredential = GoogleAuthProvider.credential(
          idToken: idToken,
        );
        credential =
            await FirebaseAuth.instance.signInWithCredential(oauthCredential);
      }

      final user = credential.user;
      if (user == null) {
        return 'no-user';
      }

      final token = await user.getIdToken();
      if (token == null || token.isEmpty) {
        return 'token-missing';
      }

      final users = FirebaseFirestore.instance.collection('users');
      final ref = users.doc(user.uid);
      final snap = await ref.get();
      if (!snap.exists) {
        final displayName = user.displayName ?? '';
        await ref.set({
          'email': user.email,
          'role': 'Jugador',
          'profile': {
            'photo_url': user.photoURL,
            'nombre': displayName,
            'ciudad': '',
            'ciudadLower': '',
            'nombreLower': displayName.toLowerCase(),
            'telefono': '',
          },
          'profileComplete': false,
          'friendIds': <String>[],
          'incomingRequests': <String>[],
          'outgoingRequests': <String>[],
          'blockedIds': <String>[],
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      } else {
        await ref.set(
          {
            'email': user.email,
            'updated_at': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }

      await saveToken(token);
      return null;
    } on FirebaseAuthException catch (e) {
      const cancelledCodes = {
        'popup-closed-by-user',
        'web-context-cancelled',
        'user-cancelled'
      };
      if (cancelledCodes.contains(e.code)) {
        return 'cancelled';
      }
      return e.code;
    } catch (_) {
      return 'unknown';
    }
  }

  Future<void> syncProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final res = await api.get('/api/users/me');
      _applyProfile(res);
    } on ApiError {
      // Silenciar errores temporales.
    }
  }

  void applyProfileResponse(Map<String, dynamic> res) {
    _applyProfile(res);
    notifyListeners();
  }

  void _applyProfile(Map<String, dynamic> res) {
    final userData = (res['user'] ?? {}) as Map<String, dynamic>;
    nick = userData['nick']?.toString();
    profileComplete = res['profileComplete'] == true;
    final profile = (res['profile'] ?? {}) as Map<String, dynamic>;
    postalCode = (profile['postal_code'] ?? profile['postalCode'])?.toString();
    homeLocationLabel =
        (profile['home_location_label'] ?? profile['homeLocationLabel'])
            ?.toString();
  }
}
