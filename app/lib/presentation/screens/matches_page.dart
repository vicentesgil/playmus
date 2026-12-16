import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:playmus/presentation/assets/app_colors.dart';
import 'package:playmus/presentation/assets/app_icons.dart';
import 'package:playmus/presentation/theme/app_spacing.dart';
import 'package:playmus/services/api_client.dart';
import 'package:playmus/services/notification_center.dart';
import 'package:playmus/services/session.dart';
import 'create_match_page.dart';
import 'match_detail_page.dart';

class MatchesPage extends StatefulWidget {
  const MatchesPage({super.key});

  @override
  State<MatchesPage> createState() => _MatchesPageState();
}

class _MatchesPageState extends State<MatchesPage> {
  List<Map<String, dynamic>> _completed = [];
  List<Map<String, dynamic>> _upcoming = [];
  List<Map<String, dynamic>> _inProgress = [];
  bool _loading = false;
  StreamSubscription<List<Map<String, dynamic>>>? _matchesSub;
  bool _matchNotificationsPrimed = false;
  final Set<String> _knownNearbyMatchIds = <String>{};

  @override
  void initState() {
    super.initState();
    _subscribeToMatches();
  }

  @override
  void dispose() {
    _matchesSub?.cancel();
    super.dispose();
  }

  void _subscribeToMatches() {
    _matchesSub?.cancel();
    final api = context.read<Session>().api;
    _matchesSub = api.watchMatches().listen((matches) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _completed = matches.where((m) => m['status'] == 'completed').toList();
        _upcoming = matches.where((m) => m['status'] == 'upcoming').toList();
        _inProgress =
            matches.where((m) => m['status'] == 'in_progress').toList();
      });
      _handleMatchNotifications(matches);
    }, onError: (error) {
      if (!mounted) return;
      final message = error is ApiError
          ? 'Error: ${error.code}'
          : 'Error al obtener partidas';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      setState(() => _loading = false);
    });
  }

  void _handleMatchNotifications(List<Map<String, dynamic>> matches) {
    if (!mounted) return;
    final session = context.read<Session>();
    final postal = session.postalCode?.trim();
    if (postal == null || postal.isEmpty) {
      _matchNotificationsPrimed = true;
      _knownNearbyMatchIds.clear();
      return;
    }
    final nearbyMatches =
        matches.where((match) => _isNearbyMatch(match, postal)).toList();
    final nearbyIds = nearbyMatches
        .map((m) => (m['id'] ?? '').toString())
        .where((id) => id.isNotEmpty)
        .toSet();
    if (!_matchNotificationsPrimed) {
      _knownNearbyMatchIds
        ..clear()
        ..addAll(nearbyIds);
      _matchNotificationsPrimed = true;
      return;
    }
    final newIds = nearbyIds.difference(_knownNearbyMatchIds);
    if (newIds.isNotEmpty) {
      final newMatches = nearbyMatches
          .where((m) => newIds.contains((m['id'] ?? '').toString()))
          .toList();
      if (newMatches.isNotEmpty) {
        final center = context.read<NotificationCenter>();
        final message = newMatches.length == 1
            ? 'Se ha organizado una partida cerca de tu zona: ${_matchDisplayName(newMatches.first)}.'
            : 'Hay ${newMatches.length} nuevas partidas cercanas a tu zona.';
        center.notify(
          NotificationChannel.matches,
          title: 'Partida cercana',
          message: message,
        );
      }
    }
    _knownNearbyMatchIds
      ..clear()
      ..addAll(nearbyIds);
  }

  bool _isNearbyMatch(Map<String, dynamic> match, String userPostal) {
    final matchPostal = _extractPostalCode(match);
    if (matchPostal == null) return false;
    if (matchPostal == userPostal) return true;
    if (matchPostal.length >= 3 && userPostal.length >= 3) {
      return matchPostal.substring(0, 3) == userPostal.substring(0, 3);
    }
    return false;
  }

  String? _extractPostalCode(Map<String, dynamic> match) {
    final candidates = [
      match['postal_code'],
      match['postalCode'],
      match['postal'],
      match['place_name'],
      match['title'],
    ];
    for (final candidate in candidates) {
      if (candidate == null) continue;
      final value = candidate.toString();
      final exp = RegExp(r'\b\d{5}\b');
      final found = exp.firstMatch(value);
      if (found != null) return found.group(0);
    }
    return null;
  }

  String _matchDisplayName(Map<String, dynamic> match) {
    final title = (match['title'] ?? '').toString().trim();
    if (title.isNotEmpty) return title;
    final place = (match['place_name'] ?? '').toString().trim();
    if (place.isNotEmpty) return place;
    return 'una partida';
  }

  Future<void> _forceRefresh() async {
    try {
      await context.read<Session>().api.get('/api/matches');
    } on ApiError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _forceRefresh,
        color: AppColors.primary,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  _buildSection(
                    title: 'En curso',
                    icon: Icons.play_circle_filled_rounded,
                    iconColor: AppColors.success,
                    matches: _inProgress,
                    emptyMessage:
                        'Cuando se completen los cupos de una partida aparecerá aquí.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _buildSection(
                    title: 'Próximas partidas',
                    icon: Icons.event_rounded,
                    iconColor: AppColors.info,
                    matches: _upcoming,
                    info:
                        'Puedes apuntarte mientras haya plazas libres. Cada partida admite un máximo de 4 jugadores.',
                    emptyMessage:
                        'Crea una partida o espera a que se publiquen nuevas fechas.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _buildSection(
                    title: 'Completadas',
                    icon: Icons.check_circle_rounded,
                    iconColor: AppColors.grayMedium,
                    matches: _completed,
                    info:
                        'El resultado se muestra cuando las cuatro plazas confirman la partida disputada.',
                    emptyMessage: 'Aún no hay partidas confirmadas.',
                  ),
                  const SizedBox(height: 80),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const CreateMatchPage()));
          if (!mounted) return;
          await _forceRefresh();
        },
        icon: const Icon(AppIcons.add),
        label: const Text('Nueva partida'),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<Map<String, dynamic>> matches,
    String? info,
    required String emptyMessage,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
              left: AppSpacing.xs, bottom: AppSpacing.sm),
          child: Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: AppSpacing.sm),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${matches.length}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (info != null)
          Padding(
            padding: const EdgeInsets.only(
                left: AppSpacing.xs, bottom: AppSpacing.sm),
            child: Text(info, style: Theme.of(context).textTheme.bodySmall),
          ),
        if (matches.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Center(
                child: Column(
                  children: [
                    Icon(icon, size: 32, color: AppColors.grayLight),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      emptyMessage,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ...matches.map(
              (m) => _MatchTile(match: m, onUpdated: _forceRefresh)),
      ],
    );
  }
}

class _MatchTile extends StatelessWidget {
  final Map<String, dynamic> match;
  final Future<void> Function() onUpdated;
  const _MatchTile({required this.match, required this.onUpdated});

  @override
  Widget build(BuildContext context) {
    final players = (match['players'] as List?)?.length ?? 0;
    final capacity = match['capacity'] as int? ?? 4;
    final needsConfirmation = match['needsConfirmationInfo'] == true;
    final isPrivate = match['is_private'] == true;
    final confirmed = match['confirmedCount'] ?? 0;
    final required = match['requiredConfirmations'] ?? capacity;
    final rawTitle = (match['title'] ?? '').toString();
    final displayTitle = rawTitle.isNotEmpty
        ? rawTitle
        : '${match['place_type']} - ${match['match_type']}';
    final imageUrl = (match['photo_url'] ?? '').toString();
    final placeName = (match['place_name'] ?? 'Sin lugar').toString();
    final dateTime = (match['date_time'] ?? '').toString();
    final status = (match['status'] ?? '').toString();

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
                builder: (_) => MatchDetailPage(match: match)),
          );
          await onUpdated();
        },
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              _buildImage(imageUrl, isPrivate),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            displayTitle,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isPrivate)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.warningLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(AppIcons.lock,
                                size: 12, color: AppColors.warning),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.place_outlined,
                            size: 14, color: AppColors.textMedium),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            placeName,
                            style: Theme.of(context).textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded,
                            size: 14, color: AppColors.textMedium),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            dateTime,
                            style: Theme.of(context).textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        _buildPlayerIndicator(players, capacity, status),
                        if (needsConfirmation) ...[
                          const SizedBox(width: AppSpacing.sm),
                          _ConfirmationChip(
                              confirmed: confirmed, required: required),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.chevron_right_rounded,
                  color: AppColors.grayMedium, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImage(String imageUrl, bool isPrivate) {
    final fallbackIcon = Icon(
      isPrivate ? AppIcons.lock : AppIcons.matchesAlt,
      color: AppColors.primary,
      size: 24,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 56,
        height: 56,
        color: AppColors.surfaceVariant,
        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(child: fallbackIcon),
              )
            : Center(child: fallbackIcon),
      ),
    );
  }

  Widget _buildPlayerIndicator(int players, int capacity, String status) {
    final fraction = players / capacity;
    Color color;
    if (status == 'completed') {
      color = AppColors.grayMedium;
    } else if (fraction >= 1) {
      color = AppColors.success;
    } else if (fraction >= 0.5) {
      color = AppColors.warning;
    } else {
      color = AppColors.info;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.people_outline_rounded, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            '$players/$capacity',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmationChip extends StatelessWidget {
  final int confirmed;
  final int required;
  const _ConfirmationChip({required this.confirmed, required this.required});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.how_to_reg_rounded,
              size: 14, color: AppColors.warning),
          const SizedBox(width: 4),
          Text(
            '$confirmed/$required',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.warning,
            ),
          ),
        ],
      ),
    );
  }
}
