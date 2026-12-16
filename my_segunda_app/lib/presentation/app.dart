import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:playmus/presentation/theme/app_theme.dart';
import 'package:playmus/presentation/screens/screens.dart';
import 'package:playmus/services/notification_center.dart';
import 'package:playmus/services/session.dart';
import 'package:playmus/services/settings_controller.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class PlayMusApp extends StatelessWidget {
  const PlayMusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsController()..load()),
        ChangeNotifierProvider(create: (_) => Session()..load()),
        ChangeNotifierProvider(
          create: (_) => NotificationCenter(appNavigatorKey),
        ),
      ],
      child: Consumer2<Session, SettingsController>(
        builder: (context, session, settings, _) {
          return MaterialApp(
            title: 'PlayMus',
            debugShowCheckedModeBanner: false,
            navigatorKey: appNavigatorKey,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
            home: session.isLoggedIn ? const HomePage() : const LoginPage(),
            routes: {
              '/login': (_) => const LoginPage(),
              '/register': (_) => const RegisterPage(),
              '/home': (_) => const HomePage(),
            },
          );
        },
      ),
    );
  }
}
