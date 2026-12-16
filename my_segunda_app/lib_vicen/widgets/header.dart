import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../app.dart';
import '../screens/screens.dart';


class Header extends StatefulWidget {
  final String title;
  final bool showBackButton;

  const Header({
    super.key,
    required this.title,
    this.showBackButton = false,
  });

  @override
  State<Header> createState() => _HeaderState();
}

class _HeaderState extends State<Header> {
  OverlayEntry? _menuOverlay;

  void _toggleMenu() {
    if (_menuOverlay != null) {
      _closeMenu();
    } else {
      _openMenu();
    }
  }

  void _openMenu() {
    final overlay = Overlay.of(context);
    _menuOverlay = OverlayEntry(
      builder: (context) => Positioned(
        top: kToolbarHeight + 30,
        right: 20,
        child: Material(
          color: Colors.transparent,
          elevation: 10,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 190,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _menuItem("Inicio"),
                _menuItem("Comunidad"),
                _menuItem("Perfil"),
                _menuItem("Partidas"),
                _menuItem("Torneos"),
                _menuItem("Mapa"),
                const Divider(),
                _menuItem("Configuración"),
                _menuItem("Cerrar sesión", isRed: true),
              ],
            ),
          ),
        ),
      ),
    );
    overlay.insert(_menuOverlay!);
  }

  void _closeMenu() {
    _menuOverlay?.remove();
    _menuOverlay = null;
  }

  void _handleMenuOption(String option) {
    _closeMenu();

    Widget? target;
    switch (option) {
      case "Inicio":
        target = const RootScreen();
        break;
      case "Comunidad":
        target = const ComunidadScreen();
        break;
      case "Perfil":
        target = const PerfilScreen();
        break;
      case "Partidas":
        target = const PartidasScreen();
        break;
      case "Torneos":
        target = const TorneosScreen();
        break;
      case "Mapa":
        target = const PantallaMapaScreen();
        break;
      case "Configuración":
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Configuración próximamente...")),
        );
        return;
      case "Cerrar sesión":
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
        return;
    }

    if (target != null) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => target!),
        (route) => false,
      );
    }
  }

  @override
  void dispose() {
    _closeMenu();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
          decoration: const BoxDecoration(
            gradient: AppTheme.headerGradient,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(26),
              bottomRight: Radius.circular(26),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 🔙 Flecha de retroceso
              if (widget.showBackButton)
                GestureDetector(
                  onTap: () {
                    if (widget.title == "Chats") {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const ComunidadScreen()),
                      );
                    } else {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const RootScreen()),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.7),
                        width: 1.2,
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                )
              else
                const SizedBox(width: 38),

              // 🧭 Título
              Text(
                widget.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Poppins',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),

              // ☰ Botón de menú
              GestureDetector(
                onTap: _toggleMenu,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.6),
                      width: 1.3,
                    ),
                  ),
                  child: const Icon(Icons.menu, color: Colors.white, size: 22),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _menuItem(String text, {bool isRed = false}) {
    return InkWell(
      onTap: () => _handleMenuOption(text),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            color: isRed ? Colors.redAccent : Colors.black87,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
