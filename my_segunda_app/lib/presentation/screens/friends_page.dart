import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:playmus/presentation/assets/app_colors.dart';
import 'package:playmus/presentation/assets/app_icons.dart';
import 'package:playmus/presentation/theme/app_spacing.dart';
import 'package:playmus/services/api_client.dart';
import 'package:playmus/services/notification_center.dart';
import 'package:playmus/services/session.dart';
import 'user_chat_page.dart';

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage>
    with SingleTickerProviderStateMixin {
  final List<Map<String, dynamic>> _friends = [];
  final List<Map<String, dynamic>> _incoming = [];
  final List<Map<String, dynamic>> _outgoing = [];
  final List<Map<String, dynamic>> _suggested = [];
  final List<Map<String, dynamic>> _blocked = [];
  final List<Map<String, dynamic>> _ranking = [];

  final _searchCtrl = TextEditingController();
  final List<Map<String, dynamic>> _searchResults = [];
  Timer? _searchDebounce;
  StreamSubscription<Map<String, dynamic>>? _communitySub;

  bool _searching = false;
  bool _loading = false;
  bool _loadingRanking = false;
  String _rankingCriterion = 'played';
  bool _refreshSearchPending = false;
  bool _notificationsPrimed = false;
  final Set<String> _knownIncomingIds = <String>{};
  final Set<String> _knownFriendIds = <String>{};

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _loading = true;
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      if (_tabController.index == 2 && _ranking.isEmpty) {
        _loadRanking();
      }
    });
    _subscribeToCommunity();
  }

  @override
  void dispose() {
    _communitySub?.cancel();
    _tabController.dispose();
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = context.read<Session>().api;
      final res = await api.get('/api/users/me/social');
      if (!mounted) return;
      setState(() {
        _assignCommunityData(res);
      });
      _handleCommunityNotifications();
      final query = _searchCtrl.text.trim();
      if (query.isNotEmpty) {
        _refreshSearchPending = false;
        unawaited(_performSearch(query));
      }
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadRanking() async {
    setState(() => _loadingRanking = true);
    try {
      final api = context.read<Session>().api;
      final res = await api
          .get('/api/users/ranking', query: {'criteria': _rankingCriterion});
      _ranking
        ..clear()
        ..addAll((res['ranking'] as List).cast<Map<String, dynamic>>());
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
      }
    } finally {
      if (mounted) setState(() => _loadingRanking = false);
    }
  }

  void _subscribeToCommunity() {
    _communitySub?.cancel();
    final api = context.read<Session>().api;
    _communitySub = api.watchCommunity().listen((data) {
      if (!mounted) return;
      setState(() {
        _assignCommunityData(data);
        _loading = false;
      });
      _handleCommunityNotifications();
      final query = _searchCtrl.text.trim();
      final shouldRefreshSearch = _refreshSearchPending && query.isNotEmpty;
      _refreshSearchPending = false;
      if (shouldRefreshSearch) {
        unawaited(_performSearch(query));
      }
    }, onError: (error) {
      if (!mounted) return;
      final message = error is ApiError
          ? 'Error: ${error.code}'
          : 'Error al actualizar la comunidad';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      setState(() => _loading = false);
    });
  }

  void _assignCommunityData(Map<String, dynamic> data) {
    _friends
      ..clear()
      ..addAll(_asUserList(data['friends']));
    _incoming
      ..clear()
      ..addAll(_asUserList(data['incomingRequests']));
    _outgoing
      ..clear()
      ..addAll(_asUserList(data['outgoingRequests']));
    _suggested
      ..clear()
      ..addAll(_asUserList(data['suggested']));
    _blocked
      ..clear()
      ..addAll(_asUserList(data['blocked']));
  }

  List<Map<String, dynamic>> _asUserList(dynamic value) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((item) =>
              item.map((key, value) => MapEntry(key.toString(), value)))
          .toList();
    }
    return <Map<String, dynamic>>[];
  }

  void _handleCommunityNotifications() {
    if (!_notificationsPrimed) {
      _knownIncomingIds
        ..clear()
        ..addAll(_idsOf(_incoming));
      _knownFriendIds
        ..clear()
        ..addAll(_idsOf(_friends));
      _notificationsPrimed = true;
      return;
    }
    final incomingIds = _idsOf(_incoming);
    final newIncoming = incomingIds.difference(_knownIncomingIds);
    if (newIncoming.isNotEmpty && mounted) {
      final names = newIncoming
          .map(_userById)
          .whereType<Map<String, dynamic>>()
          .map(_displayName)
          .toList();
      if (names.isNotEmpty) {
        final center = context.read<NotificationCenter>();
        final message = names.length == 1
            ? '${names.first} quiere ser tu amigo.'
            : 'Tienes ${names.length} nuevas solicitudes de amistad.';
        center.notify(
          NotificationChannel.friends,
          title: 'Solicitud de amistad',
          message: message,
        );
      }
    }
    _knownIncomingIds
      ..clear()
      ..addAll(incomingIds);

    final friendIds = _idsOf(_friends);
    final newFriends = friendIds.difference(_knownFriendIds);
    if (newFriends.isNotEmpty && mounted) {
      final names = newFriends
          .map(_userById)
          .whereType<Map<String, dynamic>>()
          .map(_displayName)
          .toList();
      if (names.isNotEmpty) {
        final center = context.read<NotificationCenter>();
        final message = names.length == 1
            ? '${names.first} ahora es tu amigo.'
            : 'Tienes ${names.length} nuevas amistades.';
        center.notify(
          NotificationChannel.friends,
          title: 'Nueva amistad',
          message: message,
        );
      }
    }
    _knownFriendIds
      ..clear()
      ..addAll(friendIds);
  }

  Set<String> _idsOf(List<Map<String, dynamic>> users) {
    return users.map(_userId).whereType<String>().toSet();
  }

  Map<String, dynamic>? _userById(String id) {
    for (final user in [
      ..._friends,
      ..._incoming,
      ..._outgoing,
      ..._suggested,
      ..._blocked,
    ]) {
      if (_userId(user) == id) return user;
    }
    return null;
  }

  String? _userId(Map<String, dynamic> user) {
    final raw = user['uid'] ?? user['id'] ?? user['userId'];
    if (raw == null) return null;
    final value = raw.toString().trim();
    return value.isEmpty ? null : value;
  }

  String _displayName(Map<String, dynamic> user) {
    final nick = (user['nick'] ?? '').toString().trim();
    if (nick.isNotEmpty) return nick;
    final nombre = (user['nombre'] ?? '').toString().trim();
    if (nombre.isNotEmpty) return nombre;
    return 'Jugador';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerHeight: 0,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textMedium,
              padding: const EdgeInsets.all(4),
              tabs: [
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(AppIcons.friends, size: 18),
                      const SizedBox(width: 6),
                      const Text('Amigos'),
                      if (_friends.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        _CountBadge(count: _friends.length),
                      ],
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(AppIcons.markUnread, size: 18),
                      const SizedBox(width: 6),
                      const Text('Solicitudes'),
                      if (_incoming.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        _CountBadge(
                            count: _incoming.length,
                            color: AppColors.danger),
                      ],
                    ],
                  ),
                ),
                const Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.trophy, size: 18),
                      SizedBox(width: 6),
                      Text('Ranking'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildFriendsTab(),
                _buildRequestsTab(),
                _buildRankingTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendsTab() {
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _buildSearchBar(),
          if (_searchCtrl.text.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            _buildSearchResults(),
          ],
          const SizedBox(height: AppSpacing.lg),
          _buildUserSection(
            title: 'Tus amigos',
            icon: AppIcons.friends,
            items: _friends,
            emptyMessage: 'Cuando aceptes solicitudes aparecerán aquí.',
            actionBuilder: (user) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _CircleActionButton(
                  icon: AppIcons.chat,
                  color: AppColors.info,
                  tooltip: 'Abrir chat',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          UserChatPage(peerUid: user['id'].toString()),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                _CircleActionButton(
                  icon: AppIcons.personRemove,
                  color: AppColors.danger,
                  tooltip: 'Eliminar',
                  onTap: () => _unfriend(user['id'].toString()),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildUserSection(
            title: 'Sugerencias en tu zona',
            icon: Icons.near_me_rounded,
            items: _suggested,
            emptyMessage: 'Por ahora no hay sugerencias en tu zona.',
            actionBuilder: (user) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _CircleActionButton(
                  icon: AppIcons.personAdd,
                  color: AppColors.primary,
                  tooltip: 'Enviar solicitud',
                  onTap: () => _follow(user['id'].toString()),
                ),
                const SizedBox(width: AppSpacing.xs),
                _CircleActionButton(
                  icon: AppIcons.block,
                  color: AppColors.grayMedium,
                  tooltip: 'Bloquear',
                  onTap: () => _block(user['id'].toString()),
                ),
              ],
            ),
          ),
          if (_blocked.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            _buildUserSection(
              title: 'Bloqueados',
              icon: AppIcons.block,
              items: _blocked,
              emptyMessage: '',
              actionBuilder: (user) => _CircleActionButton(
                icon: AppIcons.undo,
                color: AppColors.warning,
                tooltip: 'Desbloquear',
                onTap: () => _unblock(user['id'].toString()),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildRequestsTab() {
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _buildUserSection(
            title: 'Recibidas',
            icon: Icons.inbox_rounded,
            items: _incoming,
            emptyMessage: 'No tienes solicitudes pendientes.',
            actionBuilder: (user) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton.tonal(
                  onPressed: () => _accept(user['id'].toString()),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.successLight,
                    foregroundColor: AppColors.success,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(0, 34),
                  ),
                  child: const Text('Aceptar'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _CircleActionButton(
                  icon: AppIcons.block,
                  color: AppColors.grayMedium,
                  tooltip: 'Bloquear',
                  onTap: () => _block(user['id'].toString()),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildUserSection(
            title: 'Enviadas',
            icon: Icons.outbox_rounded,
            items: _outgoing,
            emptyMessage: 'No has enviado solicitudes recientemente.',
            actionBuilder: (user) => _CircleActionButton(
              icon: AppIcons.clear,
              color: AppColors.grayMedium,
              tooltip: 'Cancelar',
              onTap: () => _unfriend(user['id'].toString()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankingTab() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            value: _rankingCriterion,
            decoration: const InputDecoration(
              labelText: 'Clasificación según',
              prefixIcon: Icon(AppIcons.trophy),
            ),
            items: const [
              DropdownMenuItem(
                  value: 'played', child: Text('Partidas jugadas')),
              DropdownMenuItem(value: 'wins', child: Text('Partidas ganadas')),
              DropdownMenuItem(
                value: 'points',
                child: Text('Puntos en partidas puntuables'),
              ),
            ],
            onChanged: (value) {
              if (value == null || value == _rankingCriterion) return;
              setState(() => _rankingCriterion = value);
              _loadRanking();
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_loadingRanking)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (_ranking.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(AppIcons.trophy,
                        size: 48, color: AppColors.grayLight),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Aún no hay datos suficientes\npara mostrar un ranking.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: _ranking.length,
                itemBuilder: (context, index) {
                  final user = _ranking[index];
                  final nick = (user['nick'] ?? 'Jugador').toString();
                  final position = index + 1;
                  return Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _showProfile(user),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                        child: Row(
                          children: [
                            _RankBadge(position: position),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(nick,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  Text(
                                    _rankingSecondary(user),
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              _rankingValue(user),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchCtrl,
      decoration: InputDecoration(
        hintText: 'Buscar jugadores por nick o nombre...',
        prefixIcon: const Icon(AppIcons.search),
        suffixIcon: _searching
            ? const Padding(
                padding: EdgeInsets.all(AppSpacing.sm),
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : (_searchCtrl.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpiar',
                    icon: const Icon(AppIcons.close, size: 20),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _searchResults.clear());
                    },
                  )),
        filled: true,
        fillColor: AppColors.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      onChanged: _onSearchChanged,
    );
  }

  Widget _buildSearchResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Resultados',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        if (_searchResults.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Center(
                child: Text(
                  'No se encontraron usuarios con ese criterio.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          )
        else
          ..._searchResults.map((user) {
            final uid = user['id'].toString();
            final nick = (user['nick'] ?? 'Jugador').toString();
            return Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _showProfile(user),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      _UserAvatar(
                          photoUrl: user['photoUrl']?.toString(), nick: nick),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(nick,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            if (_userSubtitle(user).isNotEmpty)
                              Text(_userSubtitle(user),
                                  style:
                                      Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      _buildSearchAction(uid),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildUserSection({
    required String title,
    required IconData icon,
    required List<Map<String, dynamic>> items,
    required String emptyMessage,
    required Widget Function(Map<String, dynamic>) actionBuilder,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textMedium),
            const SizedBox(width: AppSpacing.sm),
            Text(title, style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (items.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Center(
                child: Text(
                  emptyMessage,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          )
        else
          ...items.map((user) {
            final nick = (user['nick'] ?? 'Jugador').toString();
            return Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _showProfile(user),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      _UserAvatar(
                          photoUrl: user['photoUrl']?.toString(), nick: nick),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(nick,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            if (_userSubtitle(user).isNotEmpty)
                              Text(_userSubtitle(user),
                                  style:
                                      Theme.of(context).textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      actionBuilder(user),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSearchAction(String uid) {
    if (_friends.any((u) => u['id'].toString() == uid)) {
      return _StatusChip(label: 'Amigo', color: AppColors.success);
    }
    if (_incoming.any((u) => u['id'].toString() == uid)) {
      return FilledButton.tonal(
        onPressed: () => _accept(uid),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.successLight,
          foregroundColor: AppColors.success,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          minimumSize: const Size(0, 34),
        ),
        child: const Text('Aceptar'),
      );
    }
    if (_outgoing.any((u) => u['id'].toString() == uid)) {
      return _StatusChip(label: 'Enviada', color: AppColors.warning);
    }
    if (_blocked.any((u) => u['id'].toString() == uid)) {
      return _StatusChip(label: 'Bloqueado', color: AppColors.danger);
    }
    return FilledButton.tonal(
      onPressed: () => _follow(uid),
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: const Size(0, 34),
      ),
      child: const Text('Seguir'),
    );
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      setState(() => _searchResults.clear());
      return;
    }
    _searchDebounce =
        Timer(const Duration(milliseconds: 400), () => _performSearch(query));
  }

  Future<void> _performSearch(String query) async {
    setState(() => _searching = true);
    try {
      final api = context.read<Session>().api;
      final res = await api.get('/api/users/search', query: {'q': query});
      if (!mounted) return;
      setState(() {
        _searchResults
          ..clear()
          ..addAll((res['results'] as List).cast<Map<String, dynamic>>());
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() => _searchResults.clear());
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _follow(String uid) async {
    try {
      await context.read<Session>().api.post('/api/users/$uid/follow', {});
      _refreshSearchPending = true;
    } on ApiError catch (e) {
      if (mounted) {
        final message = e.code == 'blocked_by_user'
            ? 'Este usuario no acepta solicitudes.'
            : 'Error: ${e.code}';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<void> _accept(String uid) async {
    try {
      await context.read<Session>().api.post('/api/users/$uid/accept', {});
      _refreshSearchPending = true;
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
      }
    }
  }

  Future<void> _unfriend(String uid) async {
    try {
      await context.read<Session>().api.delete('/api/users/$uid/friend');
      _refreshSearchPending = true;
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
      }
    }
  }

  Future<void> _block(String uid) async {
    try {
      await context.read<Session>().api.post('/api/users/$uid/block', {});
      _refreshSearchPending = true;
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
      }
    }
  }

  Future<void> _unblock(String uid) async {
    try {
      await context.read<Session>().api.post('/api/users/$uid/unblock', {});
      _refreshSearchPending = true;
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
      }
    }
  }

  void _showProfile(Map<String, dynamic> user) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        final nick = (user['nick'] ?? 'Jugador').toString();
        final nombre = (user['nombre'] ?? '').toString();
        final status = (user['status'] ?? '').toString();
        final photo = (user['photoUrl'] ?? '').toString();
        final location = _userLocation(user);
        return Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _UserAvatar(photoUrl: photo, nick: nick, radius: 36),
              const SizedBox(height: AppSpacing.md),
              Text(nick,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700)),
              if (nombre.isNotEmpty)
                Text(nombre,
                    style: Theme.of(context).textTheme.bodySmall),
              if (status.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text('"$status"',
                        style: const TextStyle(fontStyle: FontStyle.italic)),
                  ),
                ),
              if (location.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.place_outlined,
                        size: 16, color: AppColors.textMedium),
                    const SizedBox(width: 4),
                    Text(location,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _userSubtitle(Map<String, dynamic> user) {
    final parts = <String>[];
    final nombre = (user['nombre'] ?? '').toString();
    final status = (user['status'] ?? '').toString();
    final location = _userLocation(user);
    if (nombre.isNotEmpty) parts.add(nombre);
    if (status.isNotEmpty) parts.add('"$status"');
    if (location.isNotEmpty) parts.add(location);
    return parts.join(' · ');
  }

  String _userLocation(Map<String, dynamic> user) {
    final location = user['homeLocation'];
    if (location is Map) {
      final label = (location['label'] ?? '').toString();
      if (label.isNotEmpty) return label;
      final code = (location['code'] ?? '').toString();
      final name = (location['name'] ?? '').toString();
      if (code.isNotEmpty && name.isNotEmpty) return '$code - $name';
      return code;
    }
    final label =
        (user['homeLocationLabel'] ?? user['homeLocation'] ?? '').toString();
    if (label.isNotEmpty) return label;
    final postal = (user['postalCode'] ?? '').toString();
    return postal;
  }

  String _rankingValue(Map<String, dynamic> user) {
    switch (_rankingCriterion) {
      case 'wins':
        return '${user['wins'] ?? 0} victorias';
      case 'points':
        return '${user['points'] ?? 0} pts';
      default:
        return '${user['played'] ?? 0} partidas';
    }
  }

  String _rankingSecondary(Map<String, dynamic> user) {
    final played = user['played'] ?? 0;
    final wins = user['wins'] ?? 0;
    final puntuables = user['puntuablePlayed'] ?? 0;
    switch (_rankingCriterion) {
      case 'wins':
        return '$played jugadas · $puntuables puntuables';
      case 'points':
        return '$wins victorias · $played jugadas';
      default:
        return '$wins victorias · $puntuables puntuables';
    }
  }
}

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({this.photoUrl, required this.nick, this.radius = 22});

  final String? photoUrl;
  final String nick;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.toString() ?? '';
    final initial = nick.isNotEmpty ? nick.substring(0, 1).toUpperCase() : '?';
    if (url.isEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.primary.withOpacity(0.1),
        child: Text(
          initial,
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
            fontSize: radius * 0.7,
          ),
        ),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.avatarPlaceholder,
      child: ClipOval(
        child: Image.network(
          url,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Text(
            initial,
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: radius * 0.7,
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final child = GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 16, color: color),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: child);
    }
    return child;
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count, this.color});

  final int count;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: c.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$count',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c),
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.position});

  final int position;

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color textColor;
    if (position == 1) {
      bgColor = const Color(0xFFFBD38D);
      textColor = const Color(0xFF975A16);
    } else if (position == 2) {
      bgColor = const Color(0xFFE2E8F0);
      textColor = const Color(0xFF4A5568);
    } else if (position == 3) {
      bgColor = const Color(0xFFFED7AA);
      textColor = const Color(0xFF9C4221);
    } else {
      bgColor = AppColors.surfaceVariant;
      textColor = AppColors.textMedium;
    }
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        '#$position',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
