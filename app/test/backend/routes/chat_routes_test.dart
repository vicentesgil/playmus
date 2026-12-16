import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:playmus_backend/data/db.dart';
import 'package:playmus_backend/routes/chat.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show sqfliteFfiInit;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:test/test.dart';
import 'package:web_socket_channel/io.dart';

import '../test_helpers.dart';

void main() {
  sqfliteFfiInit();
  group('ChatRoutes', () {
    late Database db;
    late ChatRoutes routes;

    setUp(() async {
      db = await createTestDatabase();
      routes = ChatRoutes(db);
    });

    test('rejects websocket upgrade without authorization', () async {
      final response = await routes.router(Request('GET', Uri.parse('http://localhost/match/1')));
      expect(response.statusCode, 403);
    });

    test('match room closes connections for non members', () async {
      final matchId = createTestMatch(db, creatorId: await createTestUser(db, email: 'owner@test.dev'));
      final intruderId = await createTestUser(db, email: 'intruder@test.dev');
      final server = await shelf_io.serve(routes.router.call, InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close());

      final channel = IOWebSocketChannel.connect(
        Uri.parse('ws://localhost:${server.port}/match/$matchId'),
        headers: {'Authorization': bearerForUser(intruderId, email: 'intruder@test.dev')},
      );

      final message = await channel.stream.first.timeout(const Duration(seconds: 3));
      final payload = jsonDecode(message as String) as Map<String, dynamic>;
      expect(payload['type'], 'error');
      expect(payload['message'], 'not_in_match');
      await channel.sink.close();
    });

    test('dm room requires mutual follow', () async {
      final userA = await createTestUser(db, email: 'a@test.dev');
      final userB = await createTestUser(db, email: 'b@test.dev');
      addFollower(db, followerId: userA, followeeId: userB); // only one direction
      final server = await shelf_io.serve(routes.router.call, InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close());

      final channel = IOWebSocketChannel.connect(
        Uri.parse('ws://localhost:${server.port}/user/$userB'),
        headers: {'Authorization': bearerForUser(userA, email: 'a@test.dev')},
      );
      final message = await channel.stream.first.timeout(const Duration(seconds: 3));
      final payload = jsonDecode(message as String) as Map<String, dynamic>;
      expect(payload['message'], 'not_mutual_follow');
      await channel.sink.close();
    });

    test('broadcasts match messages to all participants', () async {
      final ownerId = await createTestUser(db, email: 'owner@test.dev');
      final teammateId = await createTestUser(db, email: 'mate@test.dev');
      final matchId = createTestMatch(db, creatorId: ownerId);
      addPlayerToMatch(db, matchId: matchId, userId: ownerId);
      addPlayerToMatch(db, matchId: matchId, userId: teammateId);

      final server = await shelf_io.serve(routes.router.call, InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close());

      final channelOwner = IOWebSocketChannel.connect(
        Uri.parse('ws://localhost:${server.port}/match/$matchId'),
        headers: {'Authorization': bearerForUser(ownerId, email: 'owner@test.dev')},
      );
      final channelMate = IOWebSocketChannel.connect(
        Uri.parse('ws://localhost:${server.port}/match/$matchId'),
        headers: {'Authorization': bearerForUser(teammateId, email: 'mate@test.dev')},
      );

      final ownerFuture = channelOwner.stream.first.timeout(const Duration(seconds: 5));
      final mateFuture = channelMate.stream.first.timeout(const Duration(seconds: 5));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      channelOwner.sink.add(jsonEncode({'content': 'Hola equipo'}));

      final ownerMsg = jsonDecode(await ownerFuture) as Map<String, dynamic>;
      final mateMsg = jsonDecode(await mateFuture) as Map<String, dynamic>;
      expect(ownerMsg['content'], 'Hola equipo');
      expect(ownerMsg['senderId'], ownerId);
      expect(mateMsg['content'], 'Hola equipo');
      expect(mateMsg['senderId'], ownerId);

      await channelOwner.sink.close();
      await channelMate.sink.close();
    });
  });
}
