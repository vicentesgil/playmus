import 'package:flutter/material.dart';
import 'package:playmus/presentation/assets/app_colors.dart';
import 'package:playmus/presentation/assets/app_icons.dart';
import 'package:playmus/presentation/theme/app_spacing.dart';
import 'package:playmus/presentation/theme/app_theme.dart';
import 'package:playmus/presentation/widgets/app_badge_icon.dart';
import 'package:playmus/presentation/widgets/app_header.dart';

void main() {
  runApp(const PreviewApp());
}

class PreviewApp extends StatefulWidget {
  const PreviewApp({super.key});

  @override
  State<PreviewApp> createState() => _PreviewAppState();
}

class _PreviewAppState extends State<PreviewApp> {
  bool _darkMode = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PlayMus - Preview',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: _PreviewShell(
        darkMode: _darkMode,
        onToggleDark: () => setState(() => _darkMode = !_darkMode),
      ),
    );
  }
}

class _PreviewShell extends StatefulWidget {
  const _PreviewShell({required this.darkMode, required this.onToggleDark});
  final bool darkMode;
  final VoidCallback onToggleDark;

  @override
  State<_PreviewShell> createState() => _PreviewShellState();
}

class _PreviewShellState extends State<_PreviewShell> {
  int _currentScreen = 0;

  static const _screenNames = [
    'Login',
    'Home - Partidas',
    'Home - Amigos',
    'Home - Perfil',
    'Home - Ajustes',
    'Crear Partida',
    'Detalle Partida',
    'Chat Directo',
    'Registro',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            color: AppColors.textDark,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 4,
              bottom: 4,
              left: 8,
              right: 8,
            ),
            child: Row(
              children: [
                const Text(
                  'PREVIEW',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(_screenNames.length, (i) {
                        final active = i == _currentScreen;
                        return Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: GestureDetector(
                            onTap: () => setState(() => _currentScreen = i),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.primary
                                    : Colors.white.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _screenNames[i],
                                style: TextStyle(
                                  color: active
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.6),
                                  fontSize: 11,
                                  fontWeight:
                                      active ? FontWeight.w600 : FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: widget.onToggleDark,
                  child: Icon(
                    widget.darkMode ? Icons.light_mode : Icons.dark_mode,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildScreen()),
        ],
      ),
    );
  }

  Widget _buildScreen() {
    switch (_currentScreen) {
      case 0:
        return const _PreviewLogin();
      case 1:
        return const _PreviewHome(tab: 0);
      case 2:
        return const _PreviewHome(tab: 1);
      case 3:
        return const _PreviewHome(tab: 2);
      case 4:
        return const _PreviewHome(tab: 3);
      case 5:
        return const _PreviewCreateMatch();
      case 6:
        return const _PreviewMatchDetail();
      case 7:
        return const _PreviewChat();
      case 8:
        return const _PreviewRegister();
      default:
        return const _PreviewLogin();
    }
  }
}

// ─── LOGIN ───────────────────────────────────────────────────────────

class _PreviewLogin extends StatelessWidget {
  const _PreviewLogin();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.loginGradient),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3), width: 2),
                  ),
                  child: const Icon(Icons.sports_esports,
                      size: 40, color: Colors.white),
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text(
                  'PlayMus',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -1,
                  ),
                ),
                Text(
                  'Organiza y juega al mus con estilo',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 30,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Iniciar sesión',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: AppSpacing.xs),
                        Text('Accede a tu cuenta para continuar',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: AppSpacing.xl),
                        TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        TextFormField(
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: Icon(Icons.lock_outline),
                            suffixIcon: Icon(Icons.visibility),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {},
                            child: const Text('¿Olvidaste tu contraseña?'),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        FilledButton(
                          onPressed: () {},
                          style: FilledButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16)),
                          child: const Text('Entrar'),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md),
                              child: Text('o continúa con',
                                  style:
                                      Theme.of(context).textTheme.bodySmall),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        OutlinedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.login, size: 20),
                          label: const Text('Google'),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('¿No tienes cuenta? ',
                                style:
                                    Theme.of(context).textTheme.bodySmall),
                            TextButton(
                              onPressed: () {},
                              style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap),
                              child: const Text('Crear cuenta'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── HOME ────────────────────────────────────────────────────────────

class _PreviewHome extends StatefulWidget {
  const _PreviewHome({required this.tab});
  final int tab;

  @override
  State<_PreviewHome> createState() => _PreviewHomeState();
}

class _PreviewHomeState extends State<_PreviewHome> {
  late int _idx;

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
    _idx = widget.tab;
  }

  @override
  void didUpdateWidget(covariant _PreviewHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab != widget.tab) _idx = widget.tab;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppHeader(
            title: 'PlayMus',
            subtitle: 'Organiza y juega al mus con estilo',
            actions: [
              GestureDetector(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3), width: 1.5),
                  ),
                  child: const Icon(AppIcons.logout,
                      color: AppColors.white, size: 20),
                ),
              ),
            ],
          ),
          Expanded(
            child: IndexedStack(
              index: _idx,
              children: [
                _MockMatchesTab(),
                _MockFriendsTab(),
                _MockProfileTab(),
                _MockConfigTab(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(
                color: AppColors.grayLight.withValues(alpha: 0.6), width: 1),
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
                return GestureDetector(
                  onTap: () => setState(() => _idx = i),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppBadgeIcon(
                            icon: _icons[i], showBadge: i == 0 || i == 1),
                        const SizedBox(height: 2),
                        Text(
                          _labels[i],
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            fontWeight: isActive
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isActive
                                ? AppColors.primary
                                : AppColors.grayMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── MOCK MATCHES TAB ─────────────────────────────────────────────

class _MockMatchesTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _sectionHeader(context, 'En curso', Icons.play_circle_filled_rounded,
            AppColors.success, 2),
        _matchTile(context, 'Mus en Bar La Esquina', 'Bar La Esquina',
            'Hoy 20:00', 4, 4, false, 'in_progress'),
        _matchTile(context, 'Partida viernes', 'Club Mus Madrid',
            'Vie 21:30', 3, 4, true, 'in_progress'),
        const SizedBox(height: AppSpacing.lg),
        _sectionHeader(context, 'Próximas partidas', Icons.event_rounded,
            AppColors.info, 3),
        _matchTile(context, 'Torneo amistoso', 'Casa de Juan',
            'Sáb 18:00', 2, 4, false, 'upcoming'),
        _matchTile(context, 'Mus con amigos', 'Bar El Rincón',
            'Dom 17:00', 1, 4, false, 'upcoming'),
        _matchTile(context, 'Partida puntuable', 'Club Mus BCN',
            'Lun 20:00', 0, 4, true, 'upcoming'),
        const SizedBox(height: AppSpacing.lg),
        _sectionHeader(context, 'Completadas',
            Icons.check_circle_rounded, AppColors.grayMedium, 1),
        _matchTile(context, 'Mus martes', 'Bar Los Arcos',
            'Mar 19:00', 4, 4, false, 'completed'),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _sectionHeader(BuildContext context, String title, IconData icon,
      Color color, int count) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppSpacing.sm),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          ),
        ],
      ),
    );
  }

  Widget _matchTile(BuildContext context, String title, String place,
      String dateTime, int players, int capacity, bool isPrivate, String status) {
    final fraction = players / capacity;
    Color pColor;
    if (status == 'completed') {
      pColor = AppColors.grayMedium;
    } else if (fraction >= 1) {
      pColor = AppColors.success;
    } else if (fraction >= 0.5) {
      pColor = AppColors.warning;
    } else {
      pColor = AppColors.info;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 56,
                height: 56,
                color: AppColors.surfaceVariant,
                child: Icon(
                  isPrivate ? AppIcons.lock : AppIcons.matchesAlt,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(title,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 15),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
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
                  Row(children: [
                    Icon(Icons.place_outlined,
                        size: 14, color: AppColors.textMedium),
                    const SizedBox(width: 4),
                    Text(place, style: Theme.of(context).textTheme.bodySmall),
                  ]),
                  const SizedBox(height: 2),
                  Row(children: [
                    Icon(Icons.schedule_rounded,
                        size: 14, color: AppColors.textMedium),
                    const SizedBox(width: 4),
                    Text(dateTime,
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: pColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.people_outline_rounded,
                            size: 14, color: pColor),
                        const SizedBox(width: 4),
                        Text('$players/$capacity',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: pColor)),
                      ],
                    ),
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
    );
  }
}

// ─── MOCK FRIENDS TAB ────────────────────────────────────────────

class _MockFriendsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              indicator: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1)),
                ],
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerHeight: 0,
              padding: const EdgeInsets.all(4),
              tabs: const [
                Tab(child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(AppIcons.friends, size: 18),
                  SizedBox(width: 6),
                  Text('Amigos'),
                ])),
                Tab(child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(AppIcons.markUnread, size: 18),
                  SizedBox(width: 6),
                  Text('Solicitudes'),
                ])),
                Tab(child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(AppIcons.trophy, size: 18),
                  SizedBox(width: 6),
                  Text('Ranking'),
                ])),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _friendsList(context),
                _requestsList(context),
                _rankingList(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _friendsList(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        TextField(
          decoration: InputDecoration(
            hintText: 'Buscar jugadores por nick o nombre...',
            prefixIcon: const Icon(AppIcons.search),
            filled: true,
            fillColor: AppColors.surfaceVariant,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _userSection(context, 'Tus amigos', AppIcons.friends, [
          _userCard(context, 'M', 'MusKing99', 'Madrid · "A por todas"', AppColors.info, true),
          _userCard(context, 'L', 'LauraMus', 'Barcelona · "Vamos!"', AppColors.primary, true),
          _userCard(context, 'P', 'PedroJ', 'Sevilla', AppColors.warning, true),
        ]),
        const SizedBox(height: AppSpacing.lg),
        _userSection(context, 'Sugerencias en tu zona', Icons.near_me_rounded, [
          _userCard(context, 'A', 'AnaMus23', 'Madrid', AppColors.primary, false),
          _userCard(context, 'C', 'CarlosMus', 'Madrid', AppColors.success, false),
        ]),
      ],
    );
  }

  Widget _requestsList(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _userSection(context, 'Recibidas', Icons.inbox_rounded, [
          _requestCard(context, 'J', 'JuanMus', 'Quiere ser tu amigo'),
        ]),
        const SizedBox(height: AppSpacing.lg),
        _userSection(context, 'Enviadas', Icons.outbox_rounded, [
          _pendingCard(context, 'R', 'RocioMus', 'Solicitud enviada'),
        ]),
      ],
    );
  }

  Widget _rankingList(BuildContext context) {
    final rankings = [
      ('MusKing99', '45 partidas', '#1'),
      ('LauraMus', '38 partidas', '#2'),
      ('PedroJ', '32 partidas', '#3'),
      ('AnaMus23', '28 partidas', '#4'),
      ('CarlosMus', '20 partidas', '#5'),
    ];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        DropdownButtonFormField<String>(
          initialValue: 'played',
          decoration: const InputDecoration(
            labelText: 'Clasificación según',
            prefixIcon: Icon(AppIcons.trophy),
          ),
          items: const [
            DropdownMenuItem(value: 'played', child: Text('Partidas jugadas')),
            DropdownMenuItem(value: 'wins', child: Text('Partidas ganadas')),
          ],
          onChanged: (_) {},
        ),
        const SizedBox(height: AppSpacing.lg),
        ...rankings.asMap().entries.map((e) {
          final pos = e.key + 1;
          final r = e.value;
          Color bg, tc;
          if (pos == 1) { bg = const Color(0xFFFBD38D); tc = const Color(0xFF975A16); }
          else if (pos == 2) { bg = const Color(0xFFE2E8F0); tc = const Color(0xFF4A5568); }
          else if (pos == 3) { bg = const Color(0xFFFED7AA); tc = const Color(0xFF9C4221); }
          else { bg = AppColors.surfaceVariant; tc = AppColors.textMedium; }
          return Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              child: Row(children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                      color: bg, borderRadius: BorderRadius.circular(10)),
                  alignment: Alignment.center,
                  child: Text('#$pos',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700, color: tc)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.$1,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('12 victorias · 5 puntuables',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                Text(r.$2,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.primary)),
              ]),
            ),
          );
        }),
      ],
    );
  }

  Widget _userSection(
      BuildContext context, String title, IconData icon, List<Widget> cards) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(icon, size: 18, color: AppColors.textMedium),
          const SizedBox(width: AppSpacing.sm),
          Text(title, style: Theme.of(context).textTheme.titleSmall),
        ]),
        const SizedBox(height: AppSpacing.sm),
        ...cards,
      ],
    );
  }

  Widget _userCard(BuildContext context, String initial, String nick,
      String sub, Color avatarColor, bool isFriend) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: avatarColor.withValues(alpha: 0.1),
            child: Text(initial,
                style: TextStyle(
                    color: avatarColor, fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nick, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(sub, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (isFriend)
            Row(mainAxisSize: MainAxisSize.min, children: [
              _actionCircle(AppIcons.chat, AppColors.info),
              const SizedBox(width: AppSpacing.xs),
              _actionCircle(AppIcons.personRemove, AppColors.danger),
            ])
          else
            Row(mainAxisSize: MainAxisSize.min, children: [
              _actionCircle(AppIcons.personAdd, AppColors.primary),
              const SizedBox(width: AppSpacing.xs),
              _actionCircle(AppIcons.block, AppColors.grayMedium),
            ]),
        ]),
      ),
    );
  }

  Widget _requestCard(BuildContext context, String initial, String nick, String sub) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            child: Text(initial,
                style: TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nick, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(sub, style: Theme.of(context).textTheme.bodySmall),
            ],
          )),
          FilledButton.tonal(
            onPressed: () {},
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.successLight,
              foregroundColor: AppColors.success,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              minimumSize: const Size(0, 34),
            ),
            child: const Text('Aceptar'),
          ),
        ]),
      ),
    );
  }

  Widget _pendingCard(BuildContext context, String initial, String nick, String sub) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.warning.withValues(alpha: 0.1),
            child: Text(initial,
                style: TextStyle(
                    color: AppColors.warning, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nick, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(sub, style: Theme.of(context).textTheme.bodySmall),
            ],
          )),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text('Enviada',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.warning)),
          ),
        ]),
      ),
    );
  }

  Widget _actionCircle(IconData icon, Color color) {
    return Container(
      width: 34, height: 34,
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
      child: Icon(icon, size: 16, color: color),
    );
  }
}

// ─── MOCK PROFILE TAB ────────────────────────────────────────────

class _MockProfileTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(children: [
                Stack(children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    child: Icon(AppIcons.profile,
                        size: 44, color: AppColors.primary),
                  ),
                  Positioned(
                    bottom: 0, right: 0,
                    child: Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Theme.of(context).colorScheme.surface,
                            width: 2),
                      ),
                      child: const Icon(Icons.camera_alt_rounded,
                          size: 16, color: Colors.white),
                    ),
                  ),
                ]),
                const SizedBox(height: AppSpacing.md),
                Text('MusPlayer42',
                    style: Theme.of(context).textTheme.titleLarge),
                Text('jugador@playmus.com',
                    style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Datos personales',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    initialValue: 'MusPlayer42',
                    enabled: false,
                    decoration: const InputDecoration(
                        labelText: 'Nick',
                        prefixIcon: Icon(Icons.alternate_email)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    initialValue: 'A por el mus!',
                    decoration: const InputDecoration(
                        labelText: 'Estado',
                        prefixIcon: Icon(Icons.chat_bubble_outline_rounded)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    initialValue: 'Juan García',
                    decoration: const InputDecoration(
                        labelText: 'Nombre',
                        prefixIcon: Icon(Icons.person_outline)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: 'Madrid',
                        decoration: const InputDecoration(
                            labelText: 'Ciudad',
                            prefixIcon: Icon(Icons.location_city_rounded)),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: TextFormField(
                        initialValue: '612345678',
                        decoration: const InputDecoration(
                            labelText: 'Teléfono',
                            prefixIcon: Icon(Icons.phone_outlined)),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                minimumSize: const Size(double.infinity, 0)),
            child: const Text('Guardar cambios'),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(AppIcons.lockReset),
              label: const Text('Cambiar contraseña'),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

// ─── MOCK CONFIG TAB ─────────────────────────────────────────────

class _MockConfigTab extends StatefulWidget {
  @override
  State<_MockConfigTab> createState() => _MockConfigTabState();
}

class _MockConfigTabState extends State<_MockConfigTab> {
  bool _dark = false;
  bool _notifs = true;
  double _volume = 0.7;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text('Configuración', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        Text('Ajusta tu experiencia de uso de PlayMus.',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppSpacing.xl),
        _settingsCard(context, 'Apariencia', [
          _settingRow(context, Icons.dark_mode_outlined, 'Tema oscuro',
              'Activa el tema oscuro',
              Switch.adaptive(
                  value: _dark,
                  onChanged: (v) => setState(() => _dark = v))),
        ]),
        const SizedBox(height: AppSpacing.lg),
        _settingsCard(context, 'Sonido', [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.volume_up_rounded,
                      size: 20, color: AppColors.textMedium),
                  const SizedBox(width: AppSpacing.sm),
                  const Text('Volumen'),
                  const Spacer(),
                  Text('${(_volume * 100).round()}%',
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary)),
                ]),
                Slider(
                    value: _volume,
                    onChanged: (v) => setState(() => _volume = v),
                    divisions: 10),
              ],
            ),
          ),
        ]),
        const SizedBox(height: AppSpacing.lg),
        _settingsCard(context, 'Notificaciones', [
          _settingRow(
              context,
              Icons.notifications_outlined,
              _notifs ? 'Notificaciones activas' : 'Notificaciones desactivadas',
              'Recibe alertas de partidas y amigos',
              Switch.adaptive(
                  value: _notifs,
                  onChanged: (v) => setState(() => _notifs = v))),
        ]),
        const SizedBox(height: AppSpacing.lg),
        _settingsCard(context, 'Feedback', [
          _settingRow(
              context,
              Icons.lightbulb_outline_rounded,
              'Enviar sugerencia',
              'Cuéntanos qué mejorarías',
              Icon(Icons.chevron_right_rounded, color: AppColors.grayMedium)),
        ]),
        const SizedBox(height: AppSpacing.xl),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.info_outline_rounded,
                      size: 20, color: AppColors.textMedium),
                  const SizedBox(width: AppSpacing.sm),
                  Text('Acerca de PlayMus',
                      style: Theme.of(context).textTheme.titleSmall),
                ]),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Versión MVP con partidas sociales, gestión de amigos, chat y configuración personalizable.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _settingsCard(
      BuildContext context, String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(title,
                  style: Theme.of(context).textTheme.titleSmall),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _settingRow(BuildContext context, IconData icon, String title,
      String sub, Widget trailing) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      child: Row(children: [
        Icon(icon, size: 22, color: AppColors.textMedium),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
              Text(sub, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        trailing,
      ]),
    );
  }
}

// ─── PREVIEW CREATE MATCH ────────────────────────────────────────

class _PreviewCreateMatch extends StatelessWidget {
  const _PreviewCreateMatch();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear partida')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Información básica',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    decoration: const InputDecoration(
                        labelText: 'Título de la partida',
                        prefixIcon: Icon(Icons.title_rounded)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    decoration: const InputDecoration(
                        labelText: 'Nombre del lugar',
                        prefixIcon: Icon(Icons.store_rounded)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Imagen de la partida',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    height: 160,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: AppColors.surfaceVariant,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined,
                            size: 36, color: AppColors.grayMedium),
                        const SizedBox(height: AppSpacing.sm),
                        Text('Aún no has seleccionado imagen',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () {},
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(AppIcons.photo, size: 18),
                            SizedBox(width: 6),
                            Text('Galería'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {},
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(AppIcons.uploadFile, size: 18),
                            SizedBox(width: 6),
                            Text('Archivo'),
                          ],
                        ),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Fecha y tipo',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(children: [
                      Icon(AppIcons.calendar, color: AppColors.primary),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Fecha y hora',
                                style: Theme.of(context).textTheme.bodySmall),
                            const Text('15/03/2026 a las 20:00',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      Icon(Icons.edit_rounded,
                          size: 18, color: AppColors.grayMedium),
                    ]),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.infoLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              Icon(AppIcons.info, size: 18, color: AppColors.info),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text('Cada partida admite un máximo de 4 jugadores.',
                    style: TextStyle(fontSize: 13, color: AppColors.info)),
              ),
            ]),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16)),
            child: const Text('Crear partida'),
          ),
        ],
      ),
    );
  }
}

// ─── PREVIEW MATCH DETAIL ────────────────────────────────────────

class _PreviewMatchDetail extends StatelessWidget {
  const _PreviewMatchDetail();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mus en Bar La Esquina')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _infoCard(context),
                const SizedBox(height: AppSpacing.lg),
                _teamsCard(context),
                const SizedBox(height: AppSpacing.lg),
                _resultCard(context),
                const SizedBox(height: AppSpacing.lg),
                _chatCard(context),
              ],
            ),
          ),
          _chatComposer(context),
        ],
      ),
    );
  }

  Widget _infoCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mus en Bar La Esquina',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            ...[
              (Icons.category_outlined, 'Bar · Amistosa'),
              (Icons.schedule_rounded, 'Hoy 20:00'),
              (Icons.place_outlined, 'Bar La Esquina'),
              (Icons.people_outline_rounded, 'Plazas: 4/4'),
            ].map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(children: [
                    Icon(r.$1, size: 16, color: AppColors.textMedium),
                    const SizedBox(width: AppSpacing.sm),
                    Text(r.$2),
                  ]),
                )),
          ],
        ),
      ),
    );
  }

  Widget _teamsCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Equipos', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            Row(children: [
              Expanded(child: _teamBtn('A', AppColors.teamA, AppColors.teamALight, true, 2, 2)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _teamBtn('B', AppColors.teamB, AppColors.teamBLight, false, 2, 2)),
            ]),
            const SizedBox(height: AppSpacing.md),
            _teamLabel('Equipo A', AppColors.teamA, ['MusKing99', 'LauraMus']),
            const SizedBox(height: AppSpacing.md),
            _teamLabel('Equipo B', AppColors.teamB, ['PedroJ', 'AnaMus23']),
          ],
        ),
      ),
    );
  }

  Widget _teamBtn(String team, Color color, Color light, bool selected, int c, int l) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: selected ? color : light,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.3),
            width: selected ? 2 : 1),
      ),
      child: Column(children: [
        Text('Equipo $team',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : color)),
        Text('$c/$l',
            style: TextStyle(
                fontSize: 12,
                color: selected ? Colors.white.withValues(alpha: 0.8) : color)),
      ]),
    );
  }

  Widget _teamLabel(String title, Color color, List<String> names) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 4, height: 16,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text('$title (${names.length}/2)',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        ]),
        ...names.map((n) => Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Row(children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  child: Text(n[0],
                      style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12)),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(n),
              ]),
            )),
      ],
    );
  }

  Widget _resultCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resultado', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            Row(children: [
              Expanded(
                child: FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.teamA),
                    child: const Text('Gana A')),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.teamB),
                    child: const Text('Gana B')),
              ),
            ]),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(children: [
                Icon(Icons.hourglass_top_rounded,
                    size: 20, color: AppColors.grayMedium),
                const SizedBox(width: AppSpacing.sm),
                const Expanded(
                    child: Text('Aún sin resultado.',
                        style: TextStyle(fontWeight: FontWeight.w500))),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chatCard(BuildContext context) {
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
              height: 200,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                children: [
                  _bubble('MusKing99', 'Quedamos a las 8?', false),
                  _bubble('', 'Perfecto, allí estaré!', true),
                  _bubble('LauraMus', 'Yo también voy', false),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(String sender, String text, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(isMe ? 14 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 14),
          ),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 1)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe && sender.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(sender,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary)),
              ),
            Text(text,
                style: TextStyle(
                    color: isMe ? Colors.white : AppColors.textDark,
                    fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _chatComposer(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.lg),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
            top: BorderSide(color: AppColors.grayLight.withValues(alpha: 0.6))),
      ),
      child: Row(children: [
        Expanded(
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Mensaje en la partida...',
              filled: true,
              fillColor: AppColors.surfaceVariant,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          width: 44, height: 44,
          decoration: const BoxDecoration(
              color: AppColors.primary, shape: BoxShape.circle),
          child: const Icon(AppIcons.send, size: 20, color: Colors.white),
        ),
      ]),
    );
  }
}

// ─── PREVIEW CHAT ────────────────────────────────────────────────

class _PreviewChat extends StatelessWidget {
  const _PreviewChat();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            child: Text('M',
                style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13)),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Text('MusKing99'),
        ]),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.md, horizontal: AppSpacing.lg),
              children: [
                _bubble('Hey! Partida mañana?', false),
                _bubble('Claro! A qué hora?', true),
                _bubble('A las 8 en el bar de siempre', false),
                _bubble('Perfecto, avisa a Laura y Pedro', true),
                _bubble('Ya les he escrito, confirman!', false),
                _bubble('Genial 👍', true),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.lg),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                  top: BorderSide(
                      color: AppColors.grayLight.withValues(alpha: 0.6))),
            ),
            child: Row(children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Escribe un mensaje...',
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                width: 44, height: 44,
                decoration: const BoxDecoration(
                    color: AppColors.primary, shape: BoxShape.circle),
                child:
                    const Icon(AppIcons.send, size: 20, color: Colors.white),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _bubble(String text, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primary : AppColors.surfaceVariant,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
        ),
        child: Text(text,
            style: TextStyle(
                color: isMe ? Colors.white : AppColors.textDark,
                fontSize: 14,
                height: 1.4)),
      ),
    );
  }
}

// ─── PREVIEW REGISTER ────────────────────────────────────────────

class _PreviewRegister extends StatelessWidget {
  const _PreviewRegister();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cuenta',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    decoration: const InputDecoration(
                        labelText: 'Nick',
                        prefixIcon: Icon(Icons.alternate_email)),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(children: [
                    Icon(AppIcons.info, color: AppColors.grayMedium, size: 16),
                    const SizedBox(width: AppSpacing.sm),
                    Text('Elige un nick único; será tu identificador.',
                        style: TextStyle(
                            color: AppColors.grayMedium, fontSize: 12)),
                  ]),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    decoration: const InputDecoration(
                        labelText: 'Correo electrónico',
                        prefixIcon: Icon(Icons.email_outlined)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: Icon(Icons.lock_outline),
                        suffixIcon: Icon(Icons.visibility)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Repite la contraseña',
                        prefixIcon: Icon(Icons.lock_outline),
                        suffixIcon: Icon(Icons.visibility)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Datos personales',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    decoration: const InputDecoration(
                        labelText: 'Nombre',
                        prefixIcon: Icon(Icons.person_outline)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(children: [
                    Expanded(
                      child: TextFormField(
                        decoration: const InputDecoration(
                            labelText: 'Ciudad',
                            prefixIcon: Icon(Icons.location_city_rounded)),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: TextFormField(
                        decoration: const InputDecoration(
                            labelText: 'Teléfono',
                            prefixIcon: Icon(Icons.phone_outlined)),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16)),
            child: const Text('Crear cuenta'),
          ),
        ],
      ),
    );
  }
}
