import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config_page.dart';
import 'friends_page.dart';
import 'matches_page.dart';
import 'profile_page.dart';
import 'package:playmus/presentation/assets/app_colors.dart';
import 'package:playmus/presentation/assets/app_icons.dart';
import 'package:playmus/presentation/theme/app_spacing.dart';
import 'package:playmus/presentation/widgets/app_badge_icon.dart';
import 'package:playmus/presentation/widgets/app_header.dart';
import 'package:playmus/services/notification_center.dart';
import 'package:playmus/services/session.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _idx = 0;
  bool _checkingProfile = false;
  bool _showProfileWarning = false;

  static const _labels = ['Partidas', 'Amigos', 'Perfil', 'Ajustes'];
  static const _icons = [
    AppIcons.matches,
    AppIcons.friends,
    AppIcons.profile,
    AppIcons.settings,
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(_ensureProfileComplete);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<NotificationCenter>().updateCurrentTab(_idx);
    });
  }

  Future<void> _ensureProfileComplete() async {
    setState(() => _checkingProfile = true);
    final session = context.read<Session>();
    await session.syncProfile();
    if (!mounted) return;
    setState(() {
      _showProfileWarning = !session.profileComplete;
      _checkingProfile = false;
    });
    if (_showProfileWarning && mounted) {
      _handleTabChange(2);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Completa tu perfil antes de continuar.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const MatchesPage(),
      const FriendsPage(),
      const ProfilePage(),
      const ConfigPage(),
    ];
    final notifications = context.watch<NotificationCenter>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeader(
            title: 'PlayMus',
            subtitle: 'Organiza y juega al mus con estilo',
            actions: [
              _HeaderIconButton(
                icon: AppIcons.logout,
                onPressed: () async {
                  await context.read<Session>().logout();
                  if (mounted) {
                    Navigator.pushReplacementNamed(context, '/login');
                  }
                },
              ),
            ],
          ),
          if (_checkingProfile) const LinearProgressIndicator(minHeight: 2),
          if (_showProfileWarning)
            Container(
              margin: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.warning.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(AppIcons.info, color: AppColors.warning, size: 20),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Completa todos los datos del perfil.',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.textDark),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _handleTabChange(2),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Ir al perfil'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: IndexedStack(
                key: ValueKey(_idx),
                index: _idx,
                children: pages,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(
            top: BorderSide(
              color: AppColors.grayLight.withOpacity(0.6),
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(4, (i) {
                final isActive = _idx == i;
                final hasBadge = (i == 0 && notifications.hasMatchesBadge) ||
                    (i == 1 && notifications.hasFriendsBadge);
                return _NavItem(
                  icon: _icons[i],
                  label: _labels[i],
                  isActive: isActive,
                  showBadge: hasBadge,
                  onTap: () => _handleTabChange(i),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  void _handleTabChange(int index) {
    setState(() => _idx = index);
    context.read<NotificationCenter>().updateCurrentTab(index);
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.showBadge = false,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final bool showBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBadgeIcon(icon: icon, showBadge: showBadge),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? AppColors.primary : AppColors.grayMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withOpacity(0.3),
            width: 1.5,
          ),
        ),
        child: Icon(icon, color: AppColors.white, size: 20),
      ),
    );
  }
}
