import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ApiClient {
  // Mantener constante para compatibilidad con posibles usos previos.
  static String baseUrl = const String.fromEnvironment('PLAYMUS_API_BASE',
      defaultValue: 'http://localhost:8080');

  String? token;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body,
      {bool auth = false}) async {
    try {
      if (path == '/api/auth/login') {
        final email = (body['email'] ?? '').toString().trim();
        final password = (body['password'] ?? '').toString();
        if (email.isEmpty || password.isEmpty) {
          throw ApiError('invalid_input', 400, {});
        }
        final credential = await _auth.signInWithEmailAndPassword(
            email: email, password: password);
        final user = credential.user;
        if (user == null) {
          throw ApiError('no_user', 500, {});
        }
        if (!user.emailVerified) {
          try {
            await user.sendEmailVerification();
          } catch (_) {}
          await _auth.signOut();
          throw ApiError('email_not_verified', 403, {'email': email});
        }
        final token = await user.getIdToken();
        if (token == null) {
          throw ApiError('token_missing', 500, {});
        }
        return {'token': token};
      }

      if (path == '/api/auth/register') {
        final email = (body['email'] ?? '').toString().trim();
        final password = (body['password'] ?? '').toString();
        final role = (body['role'] ?? 'Jugador').toString();
        final nick = (body['nick'] ?? '').toString().trim();
        if (email.isEmpty || password.length < 6 || nick.isEmpty) {
          throw ApiError('invalid_input', 400, {});
        }
        final nickLower = nick.toLowerCase();
        final existingNick = await _db
            .collection('users')
            .where('nickLower', isEqualTo: nickLower)
            .limit(1)
            .get();
        if (existingNick.docs.isNotEmpty) {
          throw ApiError('nick_taken', 409, {'nick': nick});
        }
        final credential = await _auth.createUserWithEmailAndPassword(
            email: email, password: password);
        final user = credential.user;
        if (user == null) {
          throw ApiError('registration_failed', 500, {});
        }

        final profile = _profilePayload(body);
        final profileComplete = _isProfileComplete(profile, nick);

        await _db.collection('users').doc(user.uid).set({
          'email': email,
          'role': role,
          'nick': nick,
          'nickLower': nickLower,
          'profile': profile,
          'profileComplete': profileComplete,
          'friendIds': <String>[],
          'incomingRequests': <String>[],
          'outgoingRequests': <String>[],
          'blockedIds': <String>[],
          'created_at': FieldValue.serverTimestamp(),
        });

        try {
          await user.sendEmailVerification();
        } catch (_) {}
        await _auth.signOut();
        return {'requiresVerification': true};
      }

      if (path == '/api/auth/forgot') {
        final email = (body['email'] ?? '').toString().trim();
        if (email.isEmpty) {
          throw ApiError('invalid_input', 400, {});
        }
        await _auth.sendPasswordResetEmail(email: email);
        return {'status': 'sent'};
      }

      if (path == '/api/matches') {
        final user = _requireUser();
        final userSnap = await _db.collection('users').doc(user.uid).get();
        final data = userSnap.data() ?? {};
        final nick = (data['nick'] ?? user.email ?? 'Jugador').toString();
        final userPhoto = (data['profile']?['photo_url'] ?? '').toString();

        final placeType =
            (body['placeType'] ?? body['place_type'] ?? '').toString();
        final matchType =
            (body['matchType'] ?? body['match_type'] ?? '').toString();
        final dateTimeRaw =
            (body['dateTime'] ?? body['date_time'] ?? '').toString();
        final placeName = (body['placeName'] ?? body['place_name'])?.toString();
        final title = (body['title'] ?? '').toString().trim();
        final matchPhotoUrl =
            (body['photoUrl'] ?? body['photo_url'] ?? '').toString().trim();
        final isPrivate =
            body['isPrivate'] == true || body['is_private'] == true;
        final accessCode =
            (body['accessCode'] ?? body['access_code'] ?? '').toString().trim();

        if (placeType.isEmpty || matchType.isEmpty || dateTimeRaw.isEmpty) {
          throw ApiError('invalid_input', 400, {});
        }
        if (isPrivate && accessCode.isEmpty) {
          throw ApiError('code_required', 400, {});
        }

        final dateTime = DateTime.tryParse(dateTimeRaw);
        if (dateTime == null) {
          throw ApiError('invalid_date', 400, {});
        }

        final existingOwned = await _db
            .collection('matches')
            .where('owner_id', isEqualTo: user.uid)
            .get();
        final now = DateTime.now();
        final cutoff = now.subtract(const Duration(hours: 1));
        final activeCount = existingOwned.docs.where((doc) {
          final docData = doc.data();
          final result =
              Map<String, dynamic>.from(docData['result'] as Map? ?? {});
          final confirmedBy = _stringList(result['confirmedBy']);
          final winner = result['winner'];
          final capacity = (docData['capacity'] ?? 4) as int;
          final requiredConfirmations = math.min(capacity, 4);
          final isCompleted =
              winner != null && confirmedBy.length >= requiredConfirmations;
          if (isCompleted) return false;
          final dateRaw = (docData['date_time'] ?? '').toString();
          final date = DateTime.tryParse(dateRaw);
          if (date != null && date.isBefore(cutoff)) {
            return false;
          }
          return true;
        }).length;
        if (activeCount >= 6) {
          throw ApiError('match_limit', 400, {});
        }

        final capacity = 4; // Requisito: maximo 4 jugadores.
        final playerEntry = {
          'uid': user.uid,
          'nick': nick,
          'joinedAt': DateTime.now().toIso8601String(),
          if (userPhoto.isNotEmpty) 'photoUrl': userPhoto,
          'team': null,
        };

        final doc = await _db.collection('matches').add({
          'owner_id': user.uid,
          'place_type': placeType,
          'place_name': placeName,
          'date_time': dateTime.toIso8601String(),
          'match_type': matchType,
          if (title.isNotEmpty) 'title': title,
          if (matchPhotoUrl.isNotEmpty) 'photo_url': matchPhotoUrl,
          'capacity': capacity,
          'players': [playerEntry],
          'playerIds': [user.uid],
          'result': {
            'winner': null,
            'confirmedBy': <String>[],
          },
          'isPrivate': isPrivate,
          if (isPrivate) 'accessCode': accessCode,
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
        return {'id': doc.id};
      }

      if (path.startsWith('/api/matches/') && path.endsWith('/join')) {
        final matchId = path.split('/')[3];
        final providedCode =
            (body['accessCode'] ?? body['access_code'] ?? '').toString().trim();
        final user = _requireUser();
        final userDataSnap = await _db.collection('users').doc(user.uid).get();
        final userData = userDataSnap.data() ?? {};
        final nick = (userData['nick'] ?? user.email ?? 'Jugador').toString();
        final userPhoto = (userData['profile']?['photo_url'] ?? '').toString();

        await _db.runTransaction((tx) async {
          final ref = _db.collection('matches').doc(matchId);
          final snap = await tx.get(ref);
          if (!snap.exists) {
            throw ApiError('not_found', 404, {});
          }
          final data = snap.data()!;
          final capacity = (data['capacity'] ?? 4) as int;
          final isPrivate = data['isPrivate'] == true;
          final accessCode = (data['accessCode'] ?? '').toString();

          final players = _mapList(data['players']);
          if (players.any((p) => p['uid'] == user.uid)) {
            return;
          }
          if (players.length >= capacity) {
            throw ApiError('full', 400, {});
          }
          if (isPrivate &&
              accessCode.isNotEmpty &&
              accessCode != providedCode) {
            throw ApiError('invalid_code', 403, {});
          }
          players.add({
            'uid': user.uid,
            'nick': nick,
            'joinedAt': DateTime.now().toIso8601String(),
            if (userPhoto.isNotEmpty) 'photoUrl': userPhoto,
            'team': null,
          });
          final result = Map<String, dynamic>.from(data['result'] as Map? ??
              {'winner': null, 'confirmedBy': <String>[]});
          final confirmedBy = _stringList(result['confirmedBy']);
          final updatedConfirmed = confirmedBy
              .where((uid) => players.any((p) => p['uid'] == uid))
              .toList();
          result['confirmedBy'] = updatedConfirmed;

          tx.update(ref, {
            'players': players,
            'playerIds': players
                .map((p) => p['uid'])
                .where((id) => id != null)
                .map((id) => id.toString())
                .toList(),
            'result': result,
            'updated_at': FieldValue.serverTimestamp(),
          });
        });

        return {'status': 'ok'};
      }

      if (path.startsWith('/api/matches/') && path.endsWith('/team')) {
        final matchId = path.split('/')[3];
        final selected = (body['team'] ?? '').toString().trim().toUpperCase();
        if (selected != 'A' && selected != 'B') {
          throw ApiError('invalid_team', 400, {});
        }
        final user = _requireUser();
        await _db.runTransaction((tx) async {
          final ref = _db.collection('matches').doc(matchId);
          final snap = await tx.get(ref);
          if (!snap.exists) {
            throw ApiError('not_found', 404, {});
          }
          final data = snap.data()!;
          final players = _mapList(data['players']);
          final index = players.indexWhere((p) => p['uid'] == user.uid);
          if (index < 0) {
            throw ApiError('not_in_match', 403, {});
          }
          final capacity = (data['capacity'] ?? 4) as int;
          final maxPerTeam = math.max(1, capacity ~/ 2);
          final currentTeam =
              (players[index]['team'] ?? '').toString().toUpperCase();
          if (currentTeam == selected) {
            return;
          }
          final teamCount = players
              .where(
                  (p) => (p['team'] ?? '').toString().toUpperCase() == selected)
              .length;
          // Allow change if current team already full but user leaving it first.
          if (teamCount >= maxPerTeam) {
            throw ApiError('team_full', 400, {'team': selected});
          }
          players[index] = {
            ...players[index],
            'team': selected,
          };
          tx.update(ref, {
            'players': players,
            'updated_at': FieldValue.serverTimestamp(),
          });
        });
        return {'status': 'ok'};
      }

      if (path.startsWith('/api/matches/') && path.endsWith('/result')) {
        final matchId = path.split('/')[3];
        final winner = (body['winner'] ?? '').toString().toUpperCase();
        if (winner != 'A' && winner != 'B') {
          throw ApiError('invalid_winner', 400, {});
        }
        final user = _requireUser();

        await _db.runTransaction((tx) async {
          final ref = _db.collection('matches').doc(matchId);
          final snap = await tx.get(ref);
          if (!snap.exists) {
            throw ApiError('not_found', 404, {});
          }
          final data = snap.data()!;
          final players = _mapList(data['players']);
          if (!players.any((p) => p['uid'] == user.uid)) {
            throw ApiError('not_in_match', 403, {});
          }
          final result = Map<String, dynamic>.from(data['result'] as Map? ??
              {'winner': null, 'confirmedBy': <String>[]});
          result['winner'] = winner;
          result['confirmedBy'] = <String>{user.uid}.toList();
          tx.update(ref, {
            'result': result,
            'updated_at': FieldValue.serverTimestamp(),
          });
        });

        return {'status': 'ok'};
      }

      if (path.startsWith('/api/matches/') && path.endsWith('/confirm')) {
        final matchId = path.split('/')[3];
        final user = _requireUser();
        await _db.runTransaction((tx) async {
          final ref = _db.collection('matches').doc(matchId);
          final snap = await tx.get(ref);
          if (!snap.exists) {
            throw ApiError('not_found', 404, {});
          }
          final data = snap.data()!;
          final players = _mapList(data['players']);
          if (!players.any((p) => p['uid'] == user.uid)) {
            throw ApiError('not_in_match', 403, {});
          }
          final result =
              Map<String, dynamic>.from(data['result'] as Map? ?? {});
          final winner = result['winner'] as String?;
          if (winner == null) {
            throw ApiError('winner_missing', 400, {});
          }
          final confirmed = _stringList(result['confirmedBy']);
          if (!confirmed.contains(user.uid)) {
            confirmed.add(user.uid);
          }
          result['confirmedBy'] = confirmed;
          tx.update(ref, {
            'result': result,
            'updated_at': FieldValue.serverTimestamp(),
          });
        });
        return {'status': 'ok'};
      }

      if (path.startsWith('/api/users/') && path.endsWith('/follow')) {
        final targetId = path.split('/')[3];
        final me = _requireUser();
        if (targetId == me.uid) {
          throw ApiError('cannot_follow_self', 400, {});
        }

        final myRef = _db.collection('users').doc(me.uid);
        final targetRef = _db.collection('users').doc(targetId);

        await _db.runTransaction((tx) async {
          final mySnap = await tx.get(myRef);
          final targetSnap = await tx.get(targetRef);
          if (!targetSnap.exists) {
            throw ApiError('user_not_found', 404, {});
          }
          final myData = mySnap.data() ?? {};
          final targetData = targetSnap.data() ?? {};
          final blockedByTarget = _stringList(targetData['blockedIds']);
          if (blockedByTarget.contains(me.uid)) {
            throw ApiError('blocked_by_user', 403, {});
          }
          final myBlocked = _stringList(myData['blockedIds']);
          if (myBlocked.contains(targetId)) {
            throw ApiError('blocked_user', 403, {});
          }
          final myFriends = _stringList(myData['friendIds']);
          if (myFriends.contains(targetId)) {
            return;
          }
          final myIncoming = _stringList(myData['incomingRequests']);
          if (myIncoming.contains(targetId)) {
            // Si ya teníamos solicitud de esta persona, aceptamos al vuelo.
            tx.update(myRef, {
              'incomingRequests': FieldValue.arrayRemove([targetId]),
              'friendIds': FieldValue.arrayUnion([targetId]),
            });
            tx.update(targetRef, {
              'outgoingRequests': FieldValue.arrayRemove([me.uid]),
              'friendIds': FieldValue.arrayUnion([me.uid]),
            });
            return;
          }
          final myOutgoing = _stringList(myData['outgoingRequests']);
          if (myOutgoing.contains(targetId)) {
            return;
          }
          tx.update(myRef, {
            'outgoingRequests': FieldValue.arrayUnion([targetId]),
          });
          tx.update(targetRef, {
            'incomingRequests': FieldValue.arrayUnion([me.uid]),
          });
        });
        return {'status': 'ok'};
      }

      if (path.startsWith('/api/users/') && path.endsWith('/accept')) {
        final requesterId = path.split('/')[3];
        final me = _requireUser();
        final myRef = _db.collection('users').doc(me.uid);
        final requesterRef = _db.collection('users').doc(requesterId);

        await _db.runTransaction((tx) async {
          final mySnap = await tx.get(myRef);
          final requesterSnap = await tx.get(requesterRef);
          if (!requesterSnap.exists) {
            throw ApiError('user_not_found', 404, {});
          }
          final myData = mySnap.data() ?? {};
          final incoming = _stringList(myData['incomingRequests']);
          if (!incoming.contains(requesterId)) {
            throw ApiError('no_request', 400, {});
          }
          tx.update(myRef, {
            'incomingRequests': FieldValue.arrayRemove([requesterId]),
            'friendIds': FieldValue.arrayUnion([requesterId]),
          });
          tx.update(requesterRef, {
            'outgoingRequests': FieldValue.arrayRemove([me.uid]),
            'friendIds': FieldValue.arrayUnion([me.uid]),
          });
        });
        return {'status': 'ok'};
      }

      if (path.startsWith('/api/users/') && path.endsWith('/block')) {
        final targetId = path.split('/')[3];
        final me = _requireUser();
        if (me.uid == targetId) {
          throw ApiError('cannot_block_self', 400, {});
        }
        final myRef = _db.collection('users').doc(me.uid);
        final targetRef = _db.collection('users').doc(targetId);
        await _db.runTransaction((tx) async {
          final targetSnap = await tx.get(targetRef);
          if (!targetSnap.exists) {
            throw ApiError('user_not_found', 404, {});
          }
          tx.update(myRef, {
            'blockedIds': FieldValue.arrayUnion([targetId]),
            'friendIds': FieldValue.arrayRemove([targetId]),
            'incomingRequests': FieldValue.arrayRemove([targetId]),
            'outgoingRequests': FieldValue.arrayRemove([targetId]),
          });
          tx.update(targetRef, {
            'friendIds': FieldValue.arrayRemove([me.uid]),
            'incomingRequests': FieldValue.arrayRemove([me.uid]),
            'outgoingRequests': FieldValue.arrayRemove([me.uid]),
          });
        });
        return {'status': 'ok'};
      }

      if (path.startsWith('/api/users/') && path.endsWith('/unblock')) {
        final targetId = path.split('/')[3];
        final me = _requireUser();
        final myRef = _db.collection('users').doc(me.uid);
        await myRef.update({
          'blockedIds': FieldValue.arrayRemove([targetId]),
        });
        return {'status': 'ok'};
      }

      if (path == '/api/support/suggestion') {
        final user = _requireUser();
        final message = (body['message'] ?? '').toString().trim();
        if (message.isEmpty) {
          throw ApiError('invalid_input', 400, {});
        }
        final targetEmail =
            (body['targetEmail'] ?? body['to'] ?? user.email ?? '').toString();
        final suggestion = {
          'userId': user.uid,
          'userEmail': user.email,
          'message': message,
          'created_at': FieldValue.serverTimestamp(),
        };
        await _db.collection('support_suggestions').add(suggestion);
        if (targetEmail.isNotEmpty) {
          await _db.collection('mail').add({
            'to': [targetEmail],
            'message': {
              'subject': 'Nueva sugerencia PlayMus',
              'text':
                  'Usuario ${user.email ?? user.uid} ha enviado una sugerencia:\n\n$message',
              'html':
                  '<p>Usuario <strong>${user.email ?? user.uid}</strong> ha enviado una sugerencia:</p><p>$message</p>',
            },
            'metadata': {
              'type': 'suggestion',
              'userId': user.uid,
            },
          });
        }
        return {'status': 'ok'};
      }

      throw ApiError('unsupported_path', 400, {'path': path});
    } on ApiError {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw ApiError(e.code, _statusFromAuth(e), {'message': e.message});
    } on FirebaseException catch (e) {
      throw ApiError(e.code, 400, {'message': e.message});
    } catch (e) {
      throw ApiError('unknown', 500, {'message': e.toString()});
    }
  }

  Future<Map<String, dynamic>> get(String path,
      {Map<String, String>? query}) async {
    try {
      if (path == '/api/matches') {
        final user = _auth.currentUser;
        final uid = user?.uid;
        final snapshots =
            await _db.collection('matches').orderBy('date_time').get();
        final now = DateTime.now();

        final matches = snapshots.docs
            .map((doc) => _buildMatchPayload(doc, now: now, uid: uid))
            .where((match) => match['expired'] != true)
            .toList();
        return {'matches': matches};
      }

      if (path == '/api/users/check-nick') {
        final raw = (query?['nick'] ?? query?['q'] ?? '').toString().trim();
        if (raw.isEmpty) {
          return {'available': false};
        }
        final exists = await _db
            .collection('users')
            .where('nickLower', isEqualTo: raw.toLowerCase())
            .limit(1)
            .get();
        return {'available': exists.docs.isEmpty};
      }

      if (path == '/api/users/search') {
        final raw = (query?['q'] ?? query?['query'] ?? '').toString().trim();
        if (raw.isEmpty) {
          return {'results': <Map<String, dynamic>>[]};
        }
        final me = _auth.currentUser;
        final qLower = raw.toLowerCase();
        final snap = await _db.collection('users').limit(50).get();
        final items = <Map<String, dynamic>>[];
        for (final doc in snap.docs) {
          if (doc.id == me?.uid) continue;
          final data = doc.data();
          final nick = (data['nick'] ?? '').toString();
          final nickLower = nick.toLowerCase();
          final profile =
              Map<String, dynamic>.from(data['profile'] as Map? ?? {});
          final nombre = (profile['nombre'] ?? '').toString();
          final nombreLower = nombre.toLowerCase();
          if (nickLower.contains(qLower) || nombreLower.contains(qLower)) {
            items.add(_userSummary(doc.id, data));
          }
          if (items.length >= 20) break;
        }
        return {'results': items};
      }

      if (path == '/api/users/me') {
        final user = _requireUser();
        final snap = await _db.collection('users').doc(user.uid).get();
        final data = snap.data() ?? {};
        final profile =
            Map<String, dynamic>.from(data['profile'] as Map? ?? {});
        return {
          'user': {
            'id': user.uid,
            'email': data['email'] ?? user.email,
            'role': data['role'] ?? 'Jugador',
            'nick': data['nick'],
          },
          'profile': profile,
          'profileComplete': data['profileComplete'] == true,
        };
      }

      if (path == '/api/users/me/social') {
        final me = _requireUser();
        final myDoc = await _db.collection('users').doc(me.uid).get();
        final myData = myDoc.data() ?? {};
        return _buildCommunityPayload(me.uid, myData);
      }

      if (path == '/api/users/ranking') {
        final criterionRaw = (query?['criteria'] ?? query?['by'] ?? 'played')
            .toString()
            .toLowerCase();
        final criterion = switch (criterionRaw) {
          'wins' => 'wins',
          'points' => 'points',
          _ => 'played',
        };

        final snapshots = await _db.collection('matches').get();
        final entries = <String, _RankingEntry>{};
        for (final doc in snapshots.docs) {
          final data = doc.data();
          final players = _mapList(data['players']);
          if (players.isEmpty) continue;
          final matchType = (data['match_type'] ?? '').toString();
          final winner = (data['result']?['winner'] ?? '').toString();
          final splitIndex = (players.length / 2).ceil();
          for (var i = 0; i < players.length; i++) {
            final player = players[i];
            final uid = (player['uid'] ?? '').toString();
            if (uid.isEmpty) continue;
            final entry = entries.putIfAbsent(
              uid,
              () => _RankingEntry(
                uid: uid,
                nick: (player['nick'] ?? 'Jugador').toString(),
                photoUrl: (player['photoUrl'] ?? '').toString(),
              ),
            );
            entry.played += 1;
            if (matchType == 'puntuable') {
              entry.puntuablePlayed += 1;
            }
            final team = i < splitIndex ? 'A' : 'B';
            if (winner.isNotEmpty) {
              if (winner == team) {
                entry.wins += 1;
                if (matchType == 'puntuable') {
                  entry.points += 3;
                }
              } else if (matchType == 'puntuable') {
                entry.points += 1;
              }
            }
          }
        }

        final ids = entries.keys.toList();
        for (var i = 0; i < ids.length; i += 10) {
          final chunk =
              ids.sublist(i, i + 10 > ids.length ? ids.length : i + 10);
          final snap = await _db
              .collection('users')
              .where(FieldPath.documentId, whereIn: chunk)
              .get();
          for (final doc in snap.docs) {
            final entry = entries[doc.id];
            if (entry == null) continue;
            final data = doc.data();
            final profile =
                Map<String, dynamic>.from(data['profile'] as Map? ?? {});
            entry.status = (profile['status'] ?? '').toString();
            entry.homeLocationLabel =
                (profile['home_location_label'] ?? '').toString();
            if (entry.nick.isEmpty) {
              entry.nick = (data['nick'] ?? 'Jugador').toString();
            }
            if ((entry.photoUrl == null || entry.photoUrl!.isEmpty) &&
                profile['photo_url'] != null) {
              entry.photoUrl = profile['photo_url'].toString();
            }
          }
        }

        final ranking = entries.values.toList()
          ..removeWhere((entry) => entry.played == 0);
        ranking.sort((a, b) {
          switch (criterion) {
            case 'wins':
              final winDiff = b.wins.compareTo(a.wins);
              if (winDiff != 0) return winDiff;
              final playedDiff = b.played.compareTo(a.played);
              if (playedDiff != 0) return playedDiff;
              return b.points.compareTo(a.points);
            case 'points':
              final pointDiff = b.points.compareTo(a.points);
              if (pointDiff != 0) return pointDiff;
              final winsDiff = b.wins.compareTo(a.wins);
              if (winsDiff != 0) return winsDiff;
              return b.played.compareTo(a.played);
            default:
              final playedDiff = b.played.compareTo(a.played);
              if (playedDiff != 0) return playedDiff;
              final winsDiff = b.wins.compareTo(a.wins);
              if (winsDiff != 0) return winsDiff;
              return b.points.compareTo(a.points);
          }
        });

        return {
          'criterion': criterion,
          'ranking': ranking.map((entry) => entry.toJson()).toList(),
        };
      }

      throw ApiError('unsupported_path', 400, {'path': path});
    } on ApiError {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw ApiError(e.code, _statusFromAuth(e), {'message': e.message});
    } on FirebaseException catch (e) {
      throw ApiError(e.code, 400, {'message': e.message});
    } catch (e) {
      throw ApiError('unknown', 500, {'message': e.toString()});
    }
  }

  Stream<Map<String, dynamic>> watchCommunity() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value(_emptyCommunityPayload());
    }
    final ref = _db.collection('users').doc(user.uid);
    return ref.snapshots().asyncMap((snapshot) async {
      try {
        final data = snapshot.data() ?? {};
        return await _buildCommunityPayload(user.uid, data);
      } catch (e) {
        if (e is ApiError) rethrow;
        throw ApiError('community_update_failed', 500, {
          'message': e.toString(),
        });
      }
    });
  }

  Stream<List<Map<String, dynamic>>> watchMatches() {
    return _db
        .collection('matches')
        .orderBy('date_time')
        .snapshots()
        .map((snapshot) {
      final now = DateTime.now();
      final uid = _auth.currentUser?.uid;
      return snapshot.docs
          .map((doc) => _buildMatchPayload(doc, now: now, uid: uid))
          .where((match) => match['expired'] != true)
          .toList();
    });
  }

  Stream<Map<String, dynamic>?> watchMatch(String matchId) {
    return _db.collection('matches').doc(matchId).snapshots().map((doc) {
      if (!doc.exists) return null;
      final now = DateTime.now();
      final uid = _auth.currentUser?.uid;
      return _buildMatchPayload(doc, now: now, uid: uid);
    });
  }

  Future<Map<String, dynamic>?> fetchMatch(String matchId) async {
    final doc = await _db.collection('matches').doc(matchId).get();
    if (!doc.exists) return null;
    final now = DateTime.now();
    final uid = _auth.currentUser?.uid;
    return _buildMatchPayload(doc, now: now, uid: uid);
  }

  Future<Map<String, dynamic>> put(
      String path, Map<String, dynamic> body) async {
    try {
      if (path == '/api/users/me') {
        final user = _requireUser();
        final ref = _db.collection('users').doc(user.uid);
        final snap = await ref.get();
        final data = snap.data() ?? {};
        var nick = data['nick']?.toString();
        final requestedNick = (body['nick'] ?? '').toString().trim();
        if ((nick == null || nick.isEmpty) && requestedNick.isNotEmpty) {
          final nickLower = requestedNick.toLowerCase();
          final existingNick = await _db
              .collection('users')
              .where('nickLower', isEqualTo: nickLower)
              .limit(1)
              .get();
          if (existingNick.docs.isNotEmpty) {
            throw ApiError('nick_taken', 409, {'nick': requestedNick});
          }
          nick = requestedNick;
        } else if (requestedNick.isNotEmpty &&
            nick != null &&
            requestedNick != nick) {
          throw ApiError('nick_locked', 400, {});
        }

        final profile = _profilePayload(body);
        final complete = _isProfileComplete(profile, nick);

        await ref.set({
          if (nick != null && nick.isNotEmpty) 'nick': nick,
          if (nick != null && nick.isNotEmpty) 'nickLower': nick.toLowerCase(),
          'profile': profile,
          'profileComplete': complete,
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        return {'status': 'ok', 'profileComplete': complete, 'nick': nick};
      }

      throw ApiError('unsupported_path', 400, {'path': path});
    } on ApiError {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw ApiError(e.code, _statusFromAuth(e), {'message': e.message});
    } on FirebaseException catch (e) {
      throw ApiError(e.code, 400, {'message': e.message});
    } catch (e) {
      throw ApiError('unknown', 500, {'message': e.toString()});
    }
  }

  Future<Map<String, dynamic>> _buildCommunityPayload(
      String uid, Map<String, dynamic> myData) async {
    final friendIds = _stringList(myData['friendIds']);
    final incomingIds = _stringList(myData['incomingRequests']);
    final outgoingIds = _stringList(myData['outgoingRequests']);
    final blockedIds = _stringList(myData['blockedIds']);
    final myCityLower =
        (myData['profile']?['ciudadLower'] ?? '').toString().trim();

    final friends = await _fetchUsers(friendIds);
    final incoming = await _fetchUsers(incomingIds);
    final outgoing = await _fetchUsers(outgoingIds);
    final blocked = await _fetchUsers(blockedIds);

    var suggested = <Map<String, dynamic>>[];
    if (myCityLower.isNotEmpty) {
      final exclusions = <String>{
        uid,
        ...friendIds,
        ...incomingIds,
        ...outgoingIds,
        ...blockedIds,
      };
      final q = await _db
          .collection('users')
          .where('profile.ciudadLower', isEqualTo: myCityLower)
          .limit(20)
          .get();
      suggested = q.docs
          .where((d) {
            final candidateId = d.id;
            if (exclusions.contains(candidateId)) return false;
            final theirBlocked = _stringList(d.data()['blockedIds']);
            if (theirBlocked.contains(uid)) return false;
            return true;
          })
          .map((d) => _userSummary(d.id, d.data()))
          .toList();
    }

    return {
      'friends': friends,
      'incomingRequests': incoming,
      'outgoingRequests': outgoing,
      'blocked': blocked,
      'suggested': suggested,
    };
  }

  Map<String, dynamic> _emptyCommunityPayload() {
    return {
      'friends': <Map<String, dynamic>>[],
      'incomingRequests': <Map<String, dynamic>>[],
      'outgoingRequests': <Map<String, dynamic>>[],
      'blocked': <Map<String, dynamic>>[],
      'suggested': <Map<String, dynamic>>[],
    };
  }

  Future<Map<String, dynamic>> delete(String path) async {
    try {
      if (path.startsWith('/api/matches/') && path.endsWith('/join')) {
        final matchId = path.split('/')[3];
        final user = _requireUser();
        await _db.runTransaction((tx) async {
          final ref = _db.collection('matches').doc(matchId);
          final snap = await tx.get(ref);
          if (!snap.exists) {
            throw ApiError('not_found', 404, {});
          }
          final data = snap.data()!;
          final players = _mapList(data['players']);
          final before = players.length;
          players.removeWhere((p) => p['uid'] == user.uid);
          if (before == players.length) {
            return;
          }
          final result =
              Map<String, dynamic>.from(data['result'] as Map? ?? {});
          final confirmed = _stringList(result['confirmedBy'])
              .where((uid) => uid != user.uid)
              .toList();
          result['confirmedBy'] = confirmed;
          tx.update(ref, {
            'players': players,
            'playerIds': players
                .map((p) => p['uid'])
                .where((id) => id != null)
                .map((id) => id.toString())
                .toList(),
            'result': result,
            'updated_at': FieldValue.serverTimestamp(),
          });
        });
        return {'status': 'ok'};
      }

      if (path.startsWith('/api/users/') && path.endsWith('/friend')) {
        final targetId = path.split('/')[3];
        final me = _requireUser();
        final myRef = _db.collection('users').doc(me.uid);
        final targetRef = _db.collection('users').doc(targetId);
        await _db.runTransaction((tx) async {
          final targetSnap = await tx.get(targetRef);
          if (!targetSnap.exists) {
            throw ApiError('user_not_found', 404, {});
          }
          tx.update(myRef, {
            'friendIds': FieldValue.arrayRemove([targetId]),
            'outgoingRequests': FieldValue.arrayRemove([targetId]),
            'incomingRequests': FieldValue.arrayRemove([targetId]),
          });
          tx.update(targetRef, {
            'friendIds': FieldValue.arrayRemove([me.uid]),
            'outgoingRequests': FieldValue.arrayRemove([me.uid]),
            'incomingRequests': FieldValue.arrayRemove([me.uid]),
          });
        });
        return {'status': 'ok'};
      }

      if (path == '/api/users/me') {
        final user = _requireUser();
        final uid = user.uid;

        // Limpiar referencias en partidas.
        final matches = await _db
            .collection('matches')
            .where('playerIds', arrayContains: uid)
            .get();
        final batch = _db.batch();
        for (final doc in matches.docs) {
          final data = doc.data();
          final players = _mapList(data['players']);
          players.removeWhere((p) => p['uid'] == uid);
          final result =
              Map<String, dynamic>.from(data['result'] as Map? ?? {});
          final confirmed = _stringList(result['confirmedBy'])
              .where((id) => id != uid)
              .toList();
          result['confirmedBy'] = confirmed;
          batch.update(doc.reference, {
            'players': players,
            'playerIds': players
                .map((p) => p['uid'])
                .where((id) => id != null)
                .map((id) => id.toString())
                .toList(),
            'result': result,
            'updated_at': FieldValue.serverTimestamp(),
          });
        }

        // Limpiar relaciones sociales.
        for (final field in [
          'friendIds',
          'incomingRequests',
          'outgoingRequests',
          'blockedIds'
        ]) {
          final query = await _db
              .collection('users')
              .where(field, arrayContains: uid)
              .get();
          for (final doc in query.docs) {
            batch.update(doc.reference, {
              field: FieldValue.arrayRemove([uid]),
            });
          }
        }

        batch.delete(_db.collection('users').doc(uid));
        await batch.commit();

        try {
          await user.delete();
        } on FirebaseAuthException catch (e) {
          if (e.code == 'requires-recent-login') {
            throw ApiError('reauth_required', 401, {});
          }
          rethrow;
        }

        return {'status': 'ok'};
      }

      throw ApiError('unsupported_path', 400, {'path': path});
    } on ApiError {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw ApiError(e.code, _statusFromAuth(e), {'message': e.message});
    } on FirebaseException catch (e) {
      throw ApiError(e.code, 400, {'message': e.message});
    } catch (e) {
      throw ApiError('unknown', 500, {'message': e.toString()});
    }
  }

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw ApiError('unauthenticated', 401, {});
    }
    return user;
  }

  Map<String, dynamic> _buildMatchPayload(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required DateTime now,
    String? uid,
  }) {
    final data = doc.data() ?? {};
    final players = _mapList(data['players']);
    final capacity = (data['capacity'] ?? 4) as int;
    final result = Map<String, dynamic>.from(data['result'] as Map? ?? {});
    final confirmedBy = _stringList(result['confirmedBy']);
    final winner = result['winner'] as String?;
    final dateRaw = (data['date_time'] ?? '').toString();
    final date = DateTime.tryParse(dateRaw) ?? now;
    final requiredConfirmations = math.min(capacity, 4);
    final status = _computeMatchStatus(
        date, players.length, capacity, winner, confirmedBy);
    final isCompleted =
        winner != null && confirmedBy.length >= requiredConfirmations;
    final deadline = date.add(const Duration(hours: 1));
    final isExpired = !isCompleted && now.isAfter(deadline);
    final isOwner = uid != null && uid == data['owner_id'];
    final userIsMember = uid != null && players.any((p) => p['uid'] == uid);
    final teamA = players
        .where((p) => (p['team'] ?? '').toString().toUpperCase() == 'A')
        .toList();
    final teamB = players
        .where((p) => (p['team'] ?? '').toString().toUpperCase() == 'B')
        .toList();
    final canVoteWinner = players.length >= capacity;

    return {
      'id': doc.id,
      'place_type': data['place_type'],
      'place_name': data['place_name'],
      'date_time': dateRaw,
      'match_type': data['match_type'],
      'title': data['title'],
      'photo_url': data['photo_url'],
      'capacity': capacity,
      'players': players,
      'playerIds': players
          .map((p) => p['uid'])
          .where((id) => id != null)
          .map((id) => id.toString())
          .toList(),
      'owner_id': data['owner_id'],
      'is_private': data['isPrivate'] == true,
      'requires_code': data['isPrivate'] == true,
      'winner': winner,
      'confirmedBy': confirmedBy,
      'status': status,
      'requiredConfirmations': requiredConfirmations,
      'confirmedCount': confirmedBy.length,
      'needsConfirmationInfo':
          winner != null && confirmedBy.length < requiredConfirmations,
      'userIsMember': userIsMember,
      'isOwner': isOwner,
      'teamA': teamA,
      'teamB': teamB,
      'canVoteWinner': canVoteWinner,
      'expired': isExpired,
      if (isOwner) 'accessCode': data['accessCode'],
    };
  }

  List<Map<String, dynamic>> _mapList(dynamic value) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((e) => e.map((key, value) => MapEntry(key.toString(), value)))
          .toList();
    }
    return [];
  }

  List<String> _stringList(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toSet().toList();
    }
    return [];
  }

  String _computeMatchStatus(DateTime date, int players, int capacity,
      String? winner, List<String> confirmedBy) {
    final required = math.min(capacity, 4);
    if (winner != null && confirmedBy.length >= required) {
      return 'completed';
    }
    final hasFullRoster = players >= capacity;
    final isFuture = date.isAfter(DateTime.now());
    if (hasFullRoster) {
      return 'in_progress';
    }
    if (isFuture) {
      return 'upcoming';
    }
    return 'in_progress';
  }

  Map<String, dynamic> _profilePayload(Map<String, dynamic> data) {
    final nombre = (data['nombre'] ?? '').toString();
    final ciudad = (data['ciudad'] ?? '').toString();
    final telefono = (data['telefono'] ?? '').toString();
    final photoUrl = (data['photoUrl'] ?? data['photo_url'])?.toString();
    final status = (data['status'] ?? data['estado'] ?? '').toString();
    final homeLocation = _normalizeLocation(
        data['homeLocation'] ?? data['preferredLocation'],
        data['postalCode'] ?? data['codigoPostal']);
    final socials = _normalizeSocials(data['socials']);

    return {
      'nombre': nombre,
      'ciudad': ciudad,
      'ciudadLower': ciudad.toLowerCase(),
      'nombreLower': nombre.toLowerCase(),
      'telefono': telefono,
      'photo_url': photoUrl,
      'status': status,
      if (homeLocation != null) 'home_location': homeLocation,
      if (homeLocation?['code'] != null) 'postal_code': homeLocation?['code'],
      if (homeLocation?['label'] != null)
        'home_location_label': homeLocation?['label'],
      'socials': socials,
    };
  }

  bool _isProfileComplete(Map<String, dynamic> profile, String? nick) {
    final requiredFields = [
      profile['nombre']?.toString().trim(),
      profile['ciudad']?.toString().trim(),
      profile['telefono']?.toString().trim(),
      profile['home_location'] is Map
          ? Map<String, dynamic>.from(profile['home_location'] as Map)['code']
              ?.toString()
              .trim()
          : null,
      nick?.trim(),
    ];
    return requiredFields
        .every((element) => element != null && element.isNotEmpty);
  }

  Future<List<Map<String, dynamic>>> _fetchUsers(List<String> ids) async {
    if (ids.isEmpty) return [];
    final futures = ids.map((id) async {
      final snap = await _db.collection('users').doc(id).get();
      if (!snap.exists) return null;
      return _userSummary(id, snap.data()!);
    });
    final results = await Future.wait(futures);
    return results.whereType<Map<String, dynamic>>().toList();
  }

  Map<String, dynamic> _userSummary(String uid, Map<String, dynamic> data) {
    final profile = Map<String, dynamic>.from(data['profile'] as Map? ?? {});
    return {
      'id': uid,
      'nick': data['nick'],
      'photoUrl': profile['photo_url'],
      'nombre': profile['nombre'],
      'status': profile['status'],
      'homeLocation': profile['home_location'],
      'homeLocationLabel': profile['home_location_label'],
      'postalCode': profile['postal_code'],
      'socials': profile['socials'],
    };
  }

  List<Map<String, String>> _normalizeSocials(dynamic value) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((item) {
            final platform = (item['platform'] ?? '').toString();
            final url = (item['url'] ?? item['handle'] ?? '').toString();
            if (platform.isEmpty || url.isEmpty) return null;
            return {'platform': platform, 'url': url};
          })
          .whereType<Map<String, String>>()
          .toList();
    }
    return const <Map<String, String>>[];
  }

  Map<String, String>? _normalizeLocation(dynamic value, dynamic fallbackCode) {
    if (value is Map) {
      final code = (value['code'] ?? fallbackCode ?? '').toString();
      final name = (value['name'] ?? value['label'] ?? '').toString();
      if (code.isEmpty || name.isEmpty) {
        if (code.isEmpty && fallbackCode != null) {
          final fallback = fallbackCode.toString();
          if (fallback.isEmpty) return null;
          final resolvedName = name.isNotEmpty ? name : 'Lugar de juego';
          return {
            'code': fallback,
            'name': resolvedName,
            'label': '$fallback - $resolvedName',
          };
        }
        return null;
      }
      return {
        'code': code,
        'name': name,
        'label': '$code - $name',
      };
    }
    if (fallbackCode != null) {
      final code = fallbackCode.toString();
      if (code.isEmpty) return null;
      return {
        'code': code,
        'name': 'Lugar de juego',
        'label': code,
      };
    }
    return null;
  }

  int _statusFromAuth(FirebaseAuthException e) {
    switch (e.code) {
      case 'wrong-password':
      case 'user-not-found':
        return 401;
      case 'email-already-in-use':
        return 409;
      case 'weak-password':
      case 'invalid-email':
        return 400;
      default:
        return 500;
    }
  }
}

class ApiError implements Exception {
  final String code;
  final int status;
  final Map<String, dynamic> body;
  ApiError(this.code, this.status, this.body);
  @override
  String toString() => 'ApiError($status, $code)';
}

class _RankingEntry {
  _RankingEntry({
    required this.uid,
    required this.nick,
    required this.photoUrl,
  });

  final String uid;
  String nick;
  String? photoUrl;
  String? status;
  String? homeLocationLabel;
  int played = 0;
  int puntuablePlayed = 0;
  int wins = 0;
  int points = 0;

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'nick': nick,
      'photoUrl': photoUrl,
      'status': status,
      'homeLocation': homeLocationLabel,
      'played': played,
      'puntuablePlayed': puntuablePlayed,
      'wins': wins,
      'points': points,
    };
  }
}
