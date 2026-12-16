import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:playmus/presentation/assets/app_colors.dart';
import 'package:playmus/presentation/assets/app_icons.dart';
import 'package:playmus/presentation/theme/app_spacing.dart';
import 'package:playmus/services/api_client.dart';
import 'package:playmus/services/notification_center.dart';
import 'package:playmus/services/session.dart';

class MatchDetailPage extends StatefulWidget {
  final Map<String, dynamic> match;
  const MatchDetailPage({super.key, required this.match});

  @override
  State<MatchDetailPage> createState() => _MatchDetailPageState();
}

class _MatchDetailPageState extends State<MatchDetailPage> {
  static const int _messageLimit = 500;
  late Map<String, dynamic> _match;
  bool _loadingAction = false;
  bool _refreshing = false;
  bool _teamUpdating = false;
  final _messages = <Map<String, dynamic>>[];
  final _msgCtrl = TextEditingController();
  final _joinCode = TextEditingController();
  final _chatScrollController = ScrollController();
  StreamSubscription<Map<String, dynamic>?>? _matchSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _chatSub;
  String? _chatMatchId;
  String? _latestMatchMessageId;
  bool _initialChatLoaded = false;

  @override
  void initState() {
    super.initState();
    _match = Map<String, dynamic>.from(widget.match);
    _subscribeToMatch();
    _setupChat();
  }

  @override
  void dispose() {
    _matchSub?.cancel();
    _chatSub?.cancel();
    _msgCtrl.dispose();
    _joinCode.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _players {
    final raw = _match['players'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => e.map((key, value) => MapEntry(key.toString(), value)))
          .toList();
    }
    return [];
  }

  bool get _isMember => _match['userIsMember'] == true;
  bool get _isOwner => _match['isOwner'] == true;
  int get _capacity => (_match['capacity'] as int?) ?? 4;
  String? get _winner => _match['winner'] as String?;
  bool get _canVoteWinner => _match['canVoteWinner'] == true;
  int get _maxPlayersPerTeam {
    final value = _capacity ~/ 2;
    return value > 0 ? value : 1;
  }

  String? get _myTeam {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    for (final player in _players) {
      if (player['uid'] == uid) {
        final team = (player['team'] ?? '').toString();
        return team.isEmpty ? null : team.toUpperCase();
      }
    }
    return null;
  }

  List<Map<String, dynamic>> _teamPlayers(String team) {
    return _players
        .where((p) => (p['team'] ?? '').toString().toUpperCase() == team)
        .toList();
  }

  List<Map<String, dynamic>> get _teamAPlayers => _teamPlayers('A');
  List<Map<String, dynamic>> get _teamBPlayers => _teamPlayers('B');
  List<Map<String, dynamic>> get _unassignedPlayers =>
      _players.where((p) => (p['team'] ?? '').toString().isEmpty).toList();

  void _setupChat() {
    final matchId = _match['id']?.toString() ?? '';
    final isMember = _isMember;
    final alreadyListening =
        _chatSub != null && _chatMatchId == matchId && isMember;
    if (alreadyListening) return;

    _chatSub?.cancel();
    _chatMatchId = null;

    if (!isMember || matchId.isEmpty) {
      if (mounted) {
        setState(() => _messages.clear());
      } else {
        _messages.clear();
      }
      _latestMatchMessageId = null;
      _initialChatLoaded = false;
      return;
    }

    if (mounted) {
      setState(() => _messages.clear());
    } else {
      _messages.clear();
    }
    _latestMatchMessageId = null;
    _initialChatLoaded = false;

    _chatMatchId = matchId;
    _chatSub = FirebaseFirestore.instance
        .collection('matches')
        .doc(matchId)
        .collection('messages')
        .orderBy('ts')
        .limitToLast(_messageLimit)
        .snapshots()
        .listen((snapshot) {
      final items = snapshot.docs
          .map((doc) => {
                'senderId': doc.data()['senderId'],
                'content': doc.data()['content'],
                'senderNick': doc.data()['senderNick'],
                'senderPhoto': doc.data()['senderPhoto'],
                'ts': doc.data()['ts'],
                'id': doc.id,
              })
          .toList();
      final latest = items.isNotEmpty ? items.last : null;
      final latestId = latest?['id']?.toString();
      final latestSender = (latest?['senderId'] ?? '').toString();
      final me = FirebaseAuth.instance.currentUser?.uid;
      final isFromPeer =
          me != null && latestSender.isNotEmpty && latestSender != me;
      final isNewMessage = _initialChatLoaded &&
          latestId != null &&
          latestId != _latestMatchMessageId;
      if (mounted) {
        setState(() {
          _messages
            ..clear()
            ..addAll(items);
        });
      } else {
        _messages
          ..clear()
          ..addAll(items);
      }
      if (mounted && isFromPeer && isNewMessage) {
        final center = context.read<NotificationCenter>();
        final nick = (latest?['senderNick'] ?? '').toString().trim();
        final displayName = nick.isNotEmpty ? nick : 'Un jugador';
        center.notify(
          NotificationChannel.matches,
          title: 'Nuevo mensaje en la partida',
          message: '$displayName ha escrito en el chat.',
        );
      }
      _latestMatchMessageId = latestId ?? _latestMatchMessageId;
      _initialChatLoaded = true;
      _scrollChatToBottom();
    }, onError: (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Error en el chat.')));
      }
    });
  }

  void _scrollChatToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _subscribeToMatch() {
    final matchId = _match['id']?.toString();
    if (matchId == null || matchId.isEmpty) return;
    _matchSub?.cancel();
    final api = context.read<Session>().api;
    _matchSub = api.watchMatch(matchId).listen((data) {
      if (!mounted) return;
      if (data == null) {
        _matchSub?.cancel();
        _chatSub?.cancel();
        _matchSub = null;
        _chatSub = null;
        _chatMatchId = null;
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('La partida ya no está disponible.')));
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
        return;
      }
      setState(() => _match = Map<String, dynamic>.from(data));
      _setupChat();
    }, onError: (error) {
      if (!mounted) return;
      final message = error is ApiError
          ? 'Error: ${error.code}'
          : 'Error al actualizar la partida';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    });
  }

  Future<void> _refreshMatch() async {
    setState(() => _refreshing = true);
    try {
      final api = context.read<Session>().api;
      final matchId = _match['id']?.toString();
      if (matchId == null || matchId.isEmpty) return;
      final updated = await api.fetchMatch(matchId);
      if (!mounted) return;
      if (updated == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('La partida ya no está disponible.')));
        _matchSub?.cancel();
        _chatSub?.cancel();
        _matchSub = null;
        _chatSub = null;
        _chatMatchId = null;
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
        return;
      }
      setState(() => _match = Map<String, dynamic>.from(updated));
      _setupChat();
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al refrescar: ${e.code}')));
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final confirmedBy = ((_match['confirmedBy'] as List?) ?? [])
        .map((e) => e.toString())
        .toList();
    final requiredConfirmations =
        (_match['requiredConfirmations'] as int?) ?? _capacity;
    final needsConfirmation =
        _winner != null && confirmedBy.length < requiredConfirmations;
    final isPrivate = _match['is_private'] == true;
    final title = (_match['title'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(title.isNotEmpty ? title : 'Detalle de partida'),
      ),
      body: Column(
        children: [
          if (_refreshing) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoCard(isPrivate),
                  const SizedBox(height: AppSpacing.lg),
                  _buildTeamsCard(),
                  const SizedBox(height: AppSpacing.lg),
                  _buildActionsCard(
                      needsConfirmation, confirmedBy, requiredConfirmations),
                  const SizedBox(height: AppSpacing.lg),
                  _buildResultCard(
                      needsConfirmation, confirmedBy, requiredConfirmations),
                  const SizedBox(height: AppSpacing.lg),
                  _buildChatSection(),
                ],
              ),
            ),
          ),
          if (_isMember) _buildChatComposer(),
        ],
      ),
    );
  }

  Widget _buildInfoCard(bool isPrivate) {
    final title = (_match['title'] ?? '').toString();
    final imageUrl = (_match['photo_url'] ?? '').toString();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imageUrl,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(AppIcons.imagePlaceholder,
                        size: 40, color: AppColors.grayMedium),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (title.isNotEmpty)
              Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            _InfoRow(
              icon: Icons.category_outlined,
              text: '${_match['place_type']} · ${_match['match_type']}',
            ),
            const SizedBox(height: AppSpacing.xs),
            _InfoRow(
              icon: Icons.schedule_rounded,
              text: '${_match['date_time']}',
            ),
            const SizedBox(height: AppSpacing.xs),
            _InfoRow(
              icon: Icons.place_outlined,
              text: '${_match['place_name'] ?? 'Sin lugar'}',
            ),
            const SizedBox(height: AppSpacing.xs),
            _InfoRow(
              icon: Icons.people_outline_rounded,
              text: 'Plazas: ${_players.length}/$_capacity',
            ),
            if (isPrivate)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(AppIcons.lock,
                          size: 16, color: AppColors.warning),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _isOwner
                              ? 'Privada · Código: ${_match['accessCode']}'
                              : 'Partida privada · Necesitas código',
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.warning),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamsCard() {
    final teamA = _teamAPlayers;
    final teamB = _teamBPlayers;
    final unassigned = _unassignedPlayers;
    final hasPlayers = _players.isNotEmpty;
    final myTeam = _myTeam;
    final maxPerTeam = _maxPlayersPerTeam;
    final isRosterFull = _players.length >= _capacity;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Equipos', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            if (!hasPlayers)
              Text('Aún no hay jugadores apuntados.',
                  style: Theme.of(context).textTheme.bodySmall)
            else ...[
              if (_isMember) ...[
                Row(
                  children: [
                    Expanded(
                      child: _TeamButton(
                        team: 'A',
                        color: AppColors.teamA,
                        lightColor: AppColors.teamALight,
                        isSelected: myTeam == 'A',
                        count: teamA.length,
                        limit: maxPerTeam,
                        onTap: (!_teamUpdating &&
                                _isMember &&
                                (teamA.length < maxPerTeam ||
                                    myTeam == 'A'))
                            ? () => _selectTeam('A')
                            : null,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _TeamButton(
                        team: 'B',
                        color: AppColors.teamB,
                        lightColor: AppColors.teamBLight,
                        isSelected: myTeam == 'B',
                        count: teamB.length,
                        limit: maxPerTeam,
                        onTap: (!_teamUpdating &&
                                _isMember &&
                                (teamB.length < maxPerTeam ||
                                    myTeam == 'B'))
                            ? () => _selectTeam('B')
                            : null,
                      ),
                    ),
                  ],
                ),
                if (_teamUpdating)
                  const Padding(
                    padding: EdgeInsets.only(top: AppSpacing.sm),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                if (!isRosterFull)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      'La votación se activa con los 4 jugadores.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.warning,
                          ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
              ],
              _teamSection('Equipo A', teamA, maxPerTeam, AppColors.teamA),
              const SizedBox(height: AppSpacing.md),
              _teamSection('Equipo B', teamB, maxPerTeam, AppColors.teamB),
              if (unassigned.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _teamSection(
                    'Sin asignar', unassigned, null, AppColors.grayMedium),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _teamSection(String title, List<Map<String, dynamic>> players,
      int? limit, Color color) {
    final label = limit != null ? '$title (${players.length}/$limit)' : title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 14)),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (players.isEmpty)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.md),
            child: Text('Sin jugadores',
                style: Theme.of(context).textTheme.bodySmall),
          )
        else
          ...players.map((p) {
            final nick = (p['nick'] ?? 'Jugador').toString();
            final photoUrl = (p['photoUrl'] ?? '').toString();
            return Padding(
              padding:
                  const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  _playerAvatar(photoUrl, nick),
                  const SizedBox(width: AppSpacing.sm),
                  Text(nick),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _playerAvatar(String photoUrl, String nick) {
    final trimmed = nick.trim();
    final initial =
        trimmed.isNotEmpty ? trimmed.substring(0, 1).toUpperCase() : '?';
    return CircleAvatar(
      radius: 16,
      backgroundColor: AppColors.primary.withOpacity(0.1),
      child: photoUrl.isEmpty
          ? Text(initial,
              style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12))
          : ClipOval(
              child: Image.network(
                photoUrl,
                width: 32,
                height: 32,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Text(initial,
                    style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12)),
              ),
            ),
    );
  }

  Widget _buildActionsCard(bool needsConfirmation, List<String> confirmedBy,
      int requiredConfirmations) {
    final hasSpace = _players.length < _capacity;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Acciones', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            if (!_isMember)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_match['is_private'] == true) ...[
                    TextField(
                      controller: _joinCode,
                      decoration: const InputDecoration(
                        labelText: 'Código de acceso',
                        prefixIcon: Icon(AppIcons.lock),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  FilledButton.icon(
                    onPressed:
                        (!_loadingAction && hasSpace) ? _joinMatch : null,
                    icon: const Icon(Icons.login_rounded),
                    label: Text(hasSpace
                        ? 'Unirme a la partida'
                        : 'Sin plazas disponibles'),
                  ),
                ],
              )
            else ...[
              OutlinedButton.icon(
                onPressed: _loadingAction ? null : _confirmLeave,
                icon: const Icon(Icons.logout_rounded),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warning,
                  side: const BorderSide(color: AppColors.warning),
                ),
                label: const Text('Abandonar partida'),
              ),
              if (needsConfirmation)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.warningLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Confirmaciones: ${confirmedBy.length}/$requiredConfirmations',
                      style:
                          const TextStyle(color: AppColors.warning, fontSize: 13),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(bool needsConfirmation, List<String> confirmedBy,
      int requiredConfirmations) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final canConfirm = _winner != null &&
        _isMember &&
        uid != null &&
        !confirmedBy.contains(uid);
    final rosterComplete = _canVoteWinner;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resultado', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed:
                        _loadingAction || !_isMember || !rosterComplete
                            ? null
                            : () => _setWinner('A'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.teamA,
                    ),
                    child: const Text('Gana A'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed:
                        _loadingAction || !_isMember || !rosterComplete
                            ? null
                            : () => _setWinner('B'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.teamB,
                    ),
                    child: const Text('Gana B'),
                  ),
                ),
              ],
            ),
            if (!rosterComplete)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  'Necesitas los 4 jugadores para votar el resultado.',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.warning),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    _winner == null
                        ? Icons.hourglass_top_rounded
                        : Icons.emoji_events_rounded,
                    size: 20,
                    color: _winner == null
                        ? AppColors.grayMedium
                        : AppColors.warning,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _winner == null
                          ? 'Aún sin resultado.'
                          : 'Resultado provisional: gana $_winner',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            if (needsConfirmation)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  'Faltan ${requiredConfirmations - confirmedBy.length} confirmación(es).',
                  style: const TextStyle(
                      color: AppColors.warning, fontSize: 13),
                ),
              ),
            if (canConfirm) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: _loadingAction ? null : _confirmResult,
                icon: const Icon(AppIcons.checkCircle),
                label: const Text('Confirmar resultado'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChatSection() {
    if (!_isMember) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Icon(AppIcons.lock, size: 20, color: AppColors.grayMedium),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Solo los jugadores inscritos pueden ver el chat.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final me = FirebaseAuth.instance.currentUser?.uid;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Chat de la partida',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            Container(
              height: 260,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _messages.isEmpty
                  ? Center(
                      child: Text('Sin mensajes aún',
                          style: Theme.of(context).textTheme.bodySmall),
                    )
                  : ListView.builder(
                      controller: _chatScrollController,
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        final senderId =
                            (msg['senderId'] ?? '').toString();
                        final isMe = senderId == me;
                        return _MatchChatBubble(
                          content: (msg['content'] ?? '').toString(),
                          senderNick:
                              (msg['senderNick'] ?? '').toString().trim(),
                          isMe: isMe,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatComposer() {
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
                controller: _msgCtrl,
                decoration: InputDecoration(
                  hintText: 'Mensaje en la partida...',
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
                icon:
                    const Icon(AppIcons.send, size: 20, color: Colors.white),
                onPressed: _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _joinMatch() async {
    setState(() => _loadingAction = true);
    try {
      await context
          .read<Session>()
          .api
          .post('/api/matches/${_match['id']}/join', {
        if (_match['is_private'] == true) 'accessCode': _joinCode.text.trim(),
      });
      if (!mounted) return;
      _joinCode.clear();
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Te has unido a la partida.')));
      await _refreshMatch();
    } on ApiError catch (e) {
      if (mounted) {
        final message = switch (e.code) {
          'invalid_code' => 'Código incorrecto.',
          'full' => 'No quedan plazas disponibles.',
          _ => 'Error: ${e.code}',
        };
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _loadingAction = false);
    }
  }

  Future<void> _confirmLeave() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Abandonar partida'),
        content: const Text(
            '¿Estás seguro? Tu puesto lo podrá ocupar otro participante.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style:
                  FilledButton.styleFrom(backgroundColor: AppColors.warning),
              child: const Text('Abandonar')),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _loadingAction = true);
    try {
      await context
          .read<Session>()
          .api
          .delete('/api/matches/${_match['id']}/join');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Has abandonado la partida.')));
      await _refreshMatch();
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
      }
    } finally {
      if (mounted) setState(() => _loadingAction = false);
    }
  }

  Future<void> _selectTeam(String team) async {
    if (_teamUpdating) return;
    final matchId = _match['id']?.toString();
    if (matchId == null || matchId.isEmpty) return;
    setState(() => _teamUpdating = true);
    try {
      await context
          .read<Session>()
          .api
          .post('/api/matches/$matchId/team', {'team': team});
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Asignado al equipo $team')));
    } on ApiError catch (e) {
      if (mounted) {
        final message = switch (e.code) {
          'invalid_team' => 'Equipo no válido.',
          'not_in_match' => 'Debes estar inscrito para elegir equipo.',
          'team_full' => 'El equipo $team está completo.',
          _ => 'Error: ${e.code}',
        };
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _teamUpdating = false);
    }
  }

  Future<void> _setWinner(String winner) async {
    setState(() => _loadingAction = true);
    try {
      await context
          .read<Session>()
          .api
          .post('/api/matches/${_match['id']}/result', {'winner': winner});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Resultado provisional: gana $winner')));
      await _refreshMatch();
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
      }
    } finally {
      if (mounted) setState(() => _loadingAction = false);
    }
  }

  Future<void> _confirmResult() async {
    setState(() => _loadingAction = true);
    try {
      await context
          .read<Session>()
          .api
          .post('/api/matches/${_match['id']}/confirm', {});
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Resultado confirmado.')));
      await _refreshMatch();
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
      }
    } finally {
      if (mounted) setState(() => _loadingAction = false);
    }
  }

  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || !_isMember) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final matchId = _match['id'].toString();
    final session = context.read<Session>();
    final currentUser = FirebaseAuth.instance.currentUser;
    final senderNick = session.nick?.trim().isNotEmpty == true
        ? session.nick
        : currentUser?.displayName;
    final senderPhoto = currentUser?.photoURL;
    await FirebaseFirestore.instance.collection('matches').doc(matchId).set(
      {'id': matchId},
      SetOptions(merge: true),
    );
    await FirebaseFirestore.instance
        .collection('matches')
        .doc(matchId)
        .collection('messages')
        .add({
      'senderId': uid,
      'content': text,
      'ts': FieldValue.serverTimestamp(),
      if (senderNick != null) 'senderNick': senderNick,
      if (senderPhoto != null) 'senderPhoto': senderPhoto,
    });
    _msgCtrl.clear();
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textMedium),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}

class _TeamButton extends StatelessWidget {
  const _TeamButton({
    required this.team,
    required this.color,
    required this.lightColor,
    required this.isSelected,
    required this.count,
    required this.limit,
    this.onTap,
  });

  final String team;
  final Color color;
  final Color lightColor;
  final bool isSelected;
  final int count;
  final int limit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? color : lightColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : color.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              'Equipo $team',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$count/$limit',
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? Colors.white.withOpacity(0.8) : color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchChatBubble extends StatelessWidget {
  const _MatchChatBubble({
    required this.content,
    required this.senderNick,
    required this.isMe,
  });

  final String content;
  final String senderNick;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(isMe ? 14 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 14),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe && senderNick.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  senderNick,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            Text(
              content,
              style: TextStyle(
                color: isMe ? Colors.white : AppColors.textDark,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
