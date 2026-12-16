import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:playmus/presentation/assets/app_colors.dart';
import 'package:playmus/presentation/assets/app_icons.dart';
import 'package:playmus/presentation/theme/app_spacing.dart';
import 'package:playmus/services/notification_center.dart';

class UserChatPage extends StatefulWidget {
  final String peerUid;
  const UserChatPage({super.key, required this.peerUid});

  @override
  State<UserChatPage> createState() => _UserChatPageState();
}

class _UserChatPageState extends State<UserChatPage> {
  static const int _messageLimit = 500;
  final _msg = TextEditingController();
  final _scrollController = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  final Map<String, Map<String, String>> _profiles = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  late final String _chatId;
  late final String _myUid;
  String? _latestMessageId;
  bool _initialMessagesLoaded = false;

  @override
  void initState() {
    super.initState();
    _myUid = FirebaseAuth.instance.currentUser!.uid;
    final you = widget.peerUid;
    final chatId = [_myUid, you]..sort();
    _chatId = chatId.join('_');
    _listenMessages();
    unawaited(_loadProfiles([_myUid, you]));
  }

  @override
  void dispose() {
    _sub?.cancel();
    _msg.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _listenMessages() {
    _sub = FirebaseFirestore.instance
        .collection('chats')
        .doc(_chatId)
        .collection('messages')
        .orderBy('ts')
        .limitToLast(_messageLimit)
        .snapshots()
        .listen((snapshot) {
      final items = snapshot.docs
          .map((d) => {
                'senderId': d.data()['senderId'],
                'content': d.data()['content'],
                'ts': d.data()['ts'],
                'id': d.id,
              })
          .toList();
      final missingUids = items
          .map((msg) => (msg['senderId'] ?? '').toString())
          .where((uid) => uid.isNotEmpty && !_profiles.containsKey(uid))
          .toSet();
      if (missingUids.isNotEmpty) {
        unawaited(_loadProfiles(missingUids.toList()));
      }
      final latest = items.isNotEmpty ? items.last : null;
      final latestId = latest?['id']?.toString();
      final latestSender = (latest?['senderId'] ?? '').toString();
      final isFromPeer = latestSender.isNotEmpty && latestSender != _myUid;
      final isNewMessage = _initialMessagesLoaded &&
          latestId != null &&
          latestId != _latestMessageId;
      if (mounted && isFromPeer && isNewMessage) {
        final center = context.read<NotificationCenter>();
        final nick = _profiles[latestSender]?['nick'] ?? 'Tu amigo';
        center.notify(
          NotificationChannel.friends,
          title: 'Nuevo mensaje',
          message: '$nick te ha escrito.',
        );
      }
      _latestMessageId = latestId ?? _latestMessageId;
      _initialMessagesLoaded = true;
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(items);
      });
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _loadProfiles(List<String> uids) async {
    final futures = uids.map((uid) async {
      if (_profiles.containsKey(uid)) return null;
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = doc.data() ?? {};
      final profile =
          Map<String, dynamic>.from(data['profile'] as Map? ?? const {});
      final nick = (data['nick'] ?? '').toString().trim();
      final photo = (profile['photo_url'] ?? '').toString();
      return MapEntry(uid, {
        'nick': nick.isNotEmpty ? nick : 'Jugador',
        'photo': photo,
      });
    });
    final entries = await Future.wait(futures);
    if (!mounted) return;
    setState(() {
      for (final entry
          in entries.whereType<MapEntry<String, Map<String, String>>>()) {
        _profiles[entry.key] = entry.value;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _peerAvatar(),
            const SizedBox(width: AppSpacing.sm),
            Text(_profiles[widget.peerUid]?['nick'] ?? 'Chat'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(AppIcons.chat,
                            size: 48, color: AppColors.grayLight),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Envía el primer mensaje',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md, horizontal: AppSpacing.lg),
                    itemCount: _messages.length,
                    itemBuilder: (context, i) {
                      final msg = _messages[i];
                      final senderId = (msg['senderId'] ?? '').toString();
                      final isMe = senderId == _myUid;
                      return _ChatBubble(
                        content: (msg['content'] ?? '').toString(),
                        isMe: isMe,
                      );
                    },
                  ),
          ),
          _buildComposer(),
        ],
      ),
    );
  }

  Widget _peerAvatar() {
    final photo = _profiles[widget.peerUid]?['photo'] ?? '';
    final nick = _profiles[widget.peerUid]?['nick'] ?? '';
    final initial =
        nick.isNotEmpty ? nick.substring(0, 1).toUpperCase() : '?';
    return CircleAvatar(
      radius: 16,
      backgroundColor: AppColors.primary.withOpacity(0.1),
      child: photo.isNotEmpty
          ? ClipOval(
              child: Image.network(
                photo,
                width: 32,
                height: 32,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Text(
                  initial,
                  style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13),
                ),
              ),
            )
          : Text(
              initial,
              style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13),
            ),
    );
  }

  Widget _buildComposer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.grayLight.withOpacity(0.6)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _msg,
                decoration: InputDecoration(
                  hintText: 'Escribe un mensaje...',
                  filled: true,
                  fillColor: AppColors.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 10),
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(AppIcons.send, size: 20, color: Colors.white),
                onPressed: _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendMessage() async {
    final text = _msg.text.trim();
    if (text.isEmpty) return;
    final you = widget.peerUid;
    await FirebaseFirestore.instance.collection('chats').doc(_chatId).set({
      'uids': [_myUid, you]
    }, SetOptions(merge: true));
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(_chatId)
        .collection('messages')
        .add({
      'senderId': _myUid,
      'content': text,
      'ts': FieldValue.serverTimestamp(),
    });
    _msg.clear();
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.content, required this.isMe});

  final String content;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primary : AppColors.surfaceVariant,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
        ),
        child: Text(
          content,
          style: TextStyle(
            color: isMe ? Colors.white : AppColors.textDark,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}
